from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node


def generate_launch_description():
    return LaunchDescription([
        DeclareLaunchArgument('play', default_value='true', description='Play through the speakers of this machine'),
        Node(package='kanti_tts', executable='speaker', parameters=[{'play': LaunchConfiguration('play')}]),
    ])
