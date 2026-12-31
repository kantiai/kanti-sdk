// Speaks every std_msgs/String on "say": through the speakers with aplay, and as audio_common_msgs/AudioData on "audio".
#include <csignal>
#include <cstdint>
#include <cstdio>
#include <memory>
#include <string>

#include "audio_common_msgs/msg/audio_data.hpp"
#include "audio_common_msgs/msg/audio_info.hpp"
#include "kanti.h"
#include "rclcpp/rclcpp.hpp"
#include "std_msgs/msg/string.hpp"


class Speaker : public rclcpp::Node
{
public:
  Speaker()
  : Node("kanti_tts")
  {
    play_ = declare_parameter("play", true);
    seed_ = static_cast<uint32_t>(declare_parameter<int64_t>("seed", KANTI_DEFAULT_SEED));
    audio_ = create_publisher<audio_common_msgs::msg::AudioData>("audio", 100);

    info_ = create_publisher<audio_common_msgs::msg::AudioInfo>(
      "audio_info", rclcpp::QoS(1).transient_local());
    audio_common_msgs::msg::AudioInfo info;
    info.channels = 1;
    info.sample_rate = kanti_sample_rate();
    info.sample_format = "S16LE";
    info.bitrate = info.sample_rate * 16;
    info.coding_format = "wave";
    info_->publish(info);

    say_ = create_subscription<std_msgs::msg::String>(
      "say", 100, [this](const std_msgs::msg::String & text) {speak(text.data);});
  }

private:
  void speak(const std::string & text)
  {
    if (play_) {
      player_ = popen("aplay -q -t raw -f S16_LE -r 24000 -c 1 -", "w");
    }
    const int result = kanti_stream(text.c_str(), seed_, &Speaker::on_samples, this);
    flush();
    if (result < 0) {
      RCLCPP_WARN(get_logger(), "\"%s\": %s", text.c_str(), kanti_strerror(result));
    }
    if (player_ && pclose(player_) != 0) {
      RCLCPP_WARN(get_logger(), "aplay did not play the sentence. Is a speaker connected?");
    }
    player_ = nullptr;
  }

  static int on_samples(const int16_t * samples, size_t count, void * self)
  {
    static_cast<Speaker *>(self)->add(samples, count);
    return 0;
  }

  void add(const int16_t * samples, size_t count)
  {
    for (size_t i = 0; i < count; ++i) {
      const auto sample = static_cast<uint16_t>(samples[i]);
      block_.data.push_back(sample & 0xff);
      block_.data.push_back(sample >> 8);
    }
    if (block_.data.size() >= 4096) {
      flush();
    }
  }

  void flush()
  {
    if (block_.data.empty()) {
      return;
    }
    audio_->publish(block_);
    if (player_) {
      fwrite(block_.data.data(), 1, block_.data.size(), player_);
    }
    block_.data.clear();
  }

  bool play_;
  uint32_t seed_;
  FILE * player_ = nullptr;
  audio_common_msgs::msg::AudioData block_;
  rclcpp::Publisher<audio_common_msgs::msg::AudioData>::SharedPtr audio_;
  rclcpp::Publisher<audio_common_msgs::msg::AudioInfo>::SharedPtr info_;
  rclcpp::Subscription<std_msgs::msg::String>::SharedPtr say_;
};

int main(int argc, char ** argv)
{
  signal(SIGPIPE, SIG_IGN);
  rclcpp::init(argc, argv);
  rclcpp::spin(std::make_shared<Speaker>());
  rclcpp::shutdown();
  return 0;
}
