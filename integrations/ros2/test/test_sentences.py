"""Speaks the 50 reference sentences through the running node and compares them sample for sample."""
from pathlib import Path
import subprocess
import time

from audio_common_msgs.msg import AudioData
import rclpy
from std_msgs.msg import String

HERE = Path(__file__).parent


def fnv1a(data):
    value = 2166136261
    for byte in data:
        value = ((value ^ byte) * 16777619) & 0xFFFFFFFF
    return value


def test_sentences():
    sentences = (HERE / 'sentences.txt').read_text().splitlines()
    expected = [[int(n) for n in line.split()] for line in (HERE / 'expected.txt').read_text().splitlines()]
    assert len(sentences) == len(expected) == 50

    speaker = subprocess.Popen(
        ['ros2', 'run', 'kanti_tts', 'speaker', '--ros-args', '-p', 'play:=false'])
    rclpy.init()
    node = rclpy.create_node('listener')
    heard = bytearray()
    node.create_subscription(AudioData, 'audio', lambda block: heard.extend(bytes(block.data)), 1000)
    say = node.create_publisher(String, 'say', 10)
    try:
        for _ in range(200):
            if say.get_subscription_count() and node.count_publishers('audio'):
                break
            rclpy.spin_once(node, timeout_sec=0.1)
        time.sleep(0.5)
        for text, (number, count, sound) in zip(sentences, expected):
            heard.clear()
            say.publish(String(data=text))
            deadline = time.monotonic() + 10
            while len(heard) < count * 2 and time.monotonic() < deadline:
                rclpy.spin_once(node, timeout_sec=0.1)
            assert len(heard) == count * 2, f'sentence {number}: {len(heard) // 2} of {count} samples'
            assert fnv1a(heard) == sound, f'sentence {number} differs'
    finally:
        node.destroy_node()
        rclpy.shutdown()
        subprocess.run(['pkill', '-P', str(speaker.pid)], check=False)
        speaker.terminate()
        speaker.wait(timeout=10)
