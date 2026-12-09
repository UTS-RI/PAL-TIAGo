# Docker image for connecting a laptop to a PAL PMB2 robot (ROS 2 Humble).
# Build from the project root with: docker build -f docker/Dockerfile -t ros2-pal-image .

# Base image: ROS 2 Humble with RViz and desktop tools
FROM osrf/ros:humble-desktop

# Extra packages: CycloneDDS middleware and the Nav2 panel for RViz
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    ros-humble-rmw-cyclonedds-cpp \
    ros-humble-key-teleop \
    ros-humble-nav2-rviz-plugins \
    && rm -rf /var/lib/apt/lists/*

# ROS settings: same domain as the robot, CycloneDDS with our config
ENV ROS_DOMAIN_ID=7
ENV RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
ENV CYCLONEDDS_URI=file:///ros2_ws/cyclonedds.xml
# Robot model files are mounted here by run.sh
ENV AMENT_PREFIX_PATH=/opt/pmb2-model

WORKDIR /ros2_ws
COPY docker/cyclonedds.xml /ros2_ws/cyclonedds.xml

# Load ROS in every interactive shell (also for "docker exec")
RUN echo "source /opt/ros/humble/setup.bash" >> /root/.bashrc
RUN echo "alias rviz_pal='rviz2 -d /view/Pal-Tiago-Base.rviz'" >> /root/.bashrc
