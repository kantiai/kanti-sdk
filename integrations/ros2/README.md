# kanti_tts: a voice for ROS 2 robots

**Publish a String, and your robot says it.** The whole English voice is 254 KB and compiled into one C++ node. No network, no API key, no model to download, no Python packages.

[![Your robot can talk](https://raw.githubusercontent.com/kantiai/kanti_tts_ros/main/assets/card.png)](https://kantiai.com/?utm_source=ros&utm_medium=listing)

[Type a sentence and hear it](https://kantiai.com/?utm_source=ros&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

```sh
mkdir -p ~/ros2_ws/src && cd ~/ros2_ws/src
git clone https://github.com/kantiai/kanti_tts_ros
cd ~/ros2_ws
rosdep install --from-paths src --ignore-src -y
colcon build --packages-select kanti_tts
source install/setup.bash
```

## Speak

```sh
ros2 launch kanti_tts say.launch.py
```

In a second terminal:

```sh
ros2 topic pub --once /say std_msgs/msg/String "{data: 'I am at the kitchen door.'}"
```

## Topics and parameters

| Topic | Type | |
|---|---|---|
| `say` | `std_msgs/String` | English text. Sentences wait for each other. |
| `audio` | `audio_common_msgs/AudioData` | The speech in small blocks, 24 kHz mono, 16 bit |
| `audio_info` | `audio_common_msgs/AudioInfo` | The format of `audio` |

| Parameter | Default | |
|---|---|---|
| `play` | `true` | Play through the speakers of this machine with `aplay` |
| `seed` | `1592594996` | Changes the delivery a little. The same text and seed always give the same audio. |

If the speaker is on another machine, set `play` to `false` and send `audio` there.

## Licence

Apache-2.0, for the node and for the voice. Need a voice of your own for your robot? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=ros&utm_medium=listing).
