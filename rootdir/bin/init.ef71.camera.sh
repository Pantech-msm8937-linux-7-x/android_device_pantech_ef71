#! /vendor/bin/sh
#
# Copyright (C) 2026 The LineageOS Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# The camera HAL counts the cameras once, from the media devices the camera
# daemon makes as it probes the sensors. Tell init when the one of the
# second sensor is there, so it restarts the provider then. Waiting in init
# would hold the property requests of the daemon, and with them the probe.

i=0
while [ ! -e /dev/media2 ] && [ $i -lt 150 ]; do
    sleep 0.1
    i=$((i + 1))
done

setprop vendor.ef71.camera_sensors_up 1
