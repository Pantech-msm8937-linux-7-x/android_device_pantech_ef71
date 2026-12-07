/*
 * Copyright (C) 2017-2018 The LineageOS Project
 * Copyright (C) 2026 The LineageOS Project
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#define LOG_TAG "android.hardware.usb@1.3-service.ef71"

#include <dirent.h>
#include <string.h>

#include <string>
#include <thread>

#include <android-base/file.h>
#include <android-base/logging.h>
#include <android-base/strings.h>
#include <cutils/uevent.h>

#include "Usb.h"

namespace android {
namespace hardware {
namespace usb {
namespace V1_3 {
namespace implementation {

static constexpr char kExtconDir[] = "/sys/class/extcon";
static constexpr int kUeventMsgLen = 2048;

/*
 * The micro-B port has no Type-C controller. The charger tells an OTG adapter
 * by the ID pin and reports it as the USB-HOST cable of its extcon device.
 */
static std::string findHostStatePath() {
    std::unique_ptr<DIR, int (*)(DIR*)> extconDir(opendir(kExtconDir), closedir);
    if (!extconDir) {
        return "";
    }

    while (struct dirent* extcon = readdir(extconDir.get())) {
        if (extcon->d_name[0] == '.') {
            continue;
        }

        std::string devicePath = std::string(kExtconDir) + "/" + extcon->d_name;
        std::unique_ptr<DIR, int (*)(DIR*)> deviceDir(opendir(devicePath.c_str()), closedir);
        if (!deviceDir) {
            continue;
        }

        while (struct dirent* cable = readdir(deviceDir.get())) {
            if (strncmp(cable->d_name, "cable.", 6) != 0) {
                continue;
            }

            std::string cablePath = devicePath + "/" + cable->d_name;
            std::string name;
            if (android::base::ReadFileToString(cablePath + "/name", &name) &&
                android::base::Trim(name) == "USB-HOST") {
                return cablePath + "/state";
            }
        }
    }

    return "";
}

static bool readHostState(const std::string& path) {
    std::string state;

    if (path.empty() || !android::base::ReadFileToString(path, &state)) {
        return false;
    }

    return android::base::Trim(state) == "1";
}

Usb::Usb() : mHostStatePath(findHostStatePath()), mHost(readHostState(mHostStatePath)) {
    if (mHostStatePath.empty()) {
        LOG(ERROR) << "No extcon device reports USB-HOST, the port stays a device";
        return;
    }

    std::thread(&Usb::ueventLoop, this).detach();
}

void Usb::ueventLoop() {
    char msg[kUeventMsgLen + 2];
    int fd = uevent_open_socket(64 * 1024, true);

    if (fd < 0) {
        LOG(ERROR) << "Cannot open the uevent socket";
        return;
    }

    while (true) {
        int n = uevent_kernel_multicast_recv(fd, msg, kUeventMsgLen);
        if (n <= 0 || n >= kUeventMsgLen) {
            continue;
        }
        msg[n] = '\0';
        msg[n + 1] = '\0';

        bool extcon = false;
        for (const char* cp = msg; *cp; cp += strlen(cp) + 1) {
            if (strcmp(cp, "SUBSYSTEM=extcon") == 0) {
                extcon = true;
                break;
            }
        }
        if (!extcon) {
            continue;
        }

        bool host = readHostState(mHostStatePath);
        {
            std::lock_guard<std::mutex> lock(mMutex);
            if (host == mHost) {
                continue;
            }
        }

        LOG(INFO) << "The port is now a " << (host ? "host" : "device");
        queryPortStatus();
    }
}

// Methods from ::android::hardware::usb::V1_0::IUsb follow.
Return<void> Usb::switchRole(const hidl_string& portName __unused,
                             const PortRole& newRole __unused) {
    LOG(ERROR) << __func__ << ": Not supported";
    return Void();
}

Return<void> Usb::queryPortStatus() {
    std::lock_guard<std::mutex> lock(mMutex);

    mHost = readHostState(mHostStatePath);

    /*
     * The framework hides the USB notification once the last device leaves
     * the bus in host mode and shows it again only when the port is reported
     * as a device, so the role has to follow the OTG adapter.
     */
    V1_0::PortStatus currentPortStatus = {
            .portName = "otg_default",
            .currentDataRole = mHost ? V1_0::PortDataRole::HOST : V1_0::PortDataRole::DEVICE,
            .currentPowerRole = mHost ? V1_0::PortPowerRole::SOURCE : V1_0::PortPowerRole::SINK,
            .currentMode = mHost ? V1_0::PortMode::DFP : V1_0::PortMode::UFP,
            .canChangeMode = false,
            .canChangeDataRole = false,
            .canChangePowerRole = false,
            .supportedModes = V1_0::PortMode::DRP,
    };

    V1_1::PortStatus_1_1 currentPortStatus_1_1 = {
            .status = currentPortStatus,
            .supportedModes = (unsigned int)V1_1::PortMode_1_1::DRP,
            .currentMode = mHost ? V1_1::PortMode_1_1::DFP : V1_1::PortMode_1_1::UFP,
    };

    V1_2::PortStatus currentPortStatus_1_2 = {
            .status_1_1 = currentPortStatus_1_1,
            .supportedContaminantProtectionModes =
                    (unsigned int)V1_2::ContaminantProtectionMode::NONE,
            .supportsEnableContaminantPresenceProtection = false,
            .contaminantProtectionStatus = V1_2::ContaminantProtectionStatus::NONE,
            .supportsEnableContaminantPresenceDetection = false,
            .contaminantDetectionStatus = V1_2::ContaminantDetectionStatus::NOT_SUPPORTED,
    };

    if (mCallback_1_2 != NULL) {
        hidl_vec<V1_2::PortStatus> vec_currentPortStatus_1_2;
        vec_currentPortStatus_1_2.resize(1);
        vec_currentPortStatus_1_2[0] = currentPortStatus_1_2;

        Return<void> ret = mCallback_1_2->notifyPortStatusChange_1_2(vec_currentPortStatus_1_2,
                                                                     V1_0::Status::SUCCESS);
        if (!ret.isOk()) {
            LOG(ERROR) << "queryPortStatus V1.2 error " << ret.description();
        }
    } else if (mCallback_1_1 != NULL) {
        hidl_vec<V1_1::PortStatus_1_1> vec_currentPortStatus_1_1;
        vec_currentPortStatus_1_1.resize(1);
        vec_currentPortStatus_1_1[0] = currentPortStatus_1_1;

        Return<void> ret = mCallback_1_1->notifyPortStatusChange_1_1(vec_currentPortStatus_1_1,
                                                                     V1_0::Status::SUCCESS);
        if (!ret.isOk()) {
            LOG(ERROR) << "queryPortStatus V1.1 error " << ret.description();
        }
    } else if (mCallback != NULL) {
        hidl_vec<V1_0::PortStatus> vec_currentPortStatus;
        vec_currentPortStatus.resize(1);
        vec_currentPortStatus[0] = currentPortStatus;

        Return<void> ret =
                mCallback->notifyPortStatusChange(vec_currentPortStatus, V1_0::Status::SUCCESS);
        if (!ret.isOk()) {
            LOG(ERROR) << "queryPortStatus V1.0 error " << ret.description();
        }
    } else {
        LOG(INFO) << "Notifying userspace skipped. Callback is NULL";
    }

    return Void();
}

Return<void> Usb::setCallback(const sp<V1_0::IUsbCallback>& callback) {
    std::lock_guard<std::mutex> lock(mMutex);

    mCallback = callback;
    mCallback_1_1 = V1_1::IUsbCallback::castFrom(mCallback);
    mCallback_1_2 = V1_2::IUsbCallback::castFrom(mCallback);

    LOG(INFO) << "registering callback";

    return Void();
}

// Methods from ::android::hardware::usb::V1_2::IUsb follow.
Return<void> Usb::enableContaminantPresenceDetection(const hidl_string& portName __unused,
                                                     bool enable __unused) {
    LOG(ERROR) << __func__ << ": Not supported";
    return Void();
}

Return<void> Usb::enableContaminantPresenceProtection(const hidl_string& portName __unused,
                                                      bool enable __unused) {
    LOG(ERROR) << __func__ << ": Not supported";
    return Void();
}

// Methods from ::android::hardware::usb::V1_3::IUsb follow.
Return<bool> Usb::enableUsbDataSignal(bool enable __unused) {
    LOG(ERROR) << __func__ << ": Not supported";
    return false;
}

}  // namespace implementation
}  // namespace V1_3
}  // namespace usb
}  // namespace hardware
}  // namespace android
