# Initialize Environment for Autoware and CARLA Bridge
## Requirements
* System Packages
    * `nvidia-container-toolkit`
* Python Packages
    * `rocker`
* Docker Images
    * `tumgeka/carla-autoware-bridge:latest`
    * `carlasim/carla:0.9.15`
    * `ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64`
* Git Repository
    * https://github.com/autowarefoundation/autoware.git ( in Autoware Environment )
      * Tag: `2024.01`
    * https://github.com/TUMFTM/Carla_t2.git ( in CARLA Bridge Environment )

## Steps to Initialize Environment
### Commont Environment Setup
1. Install Required Packages
```shell
sudo apt update -y
sudo apt install -y \
     nvidia-container-toolkit
```

2. Install Required Python Packages
```shell
pip3 install rocker
```

2. Download Required Docker Images
```shell
docker pull tumgeka/carla-autoware-bridge:latest
docker pull carlasim/carla :0.9.15
docker pull ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64
```

3. Create and Change to the Working Directory. It's `${HOME}/carla-autoware-bridge` by default.
```shell
mkdir -p ${HOME}/carla-autoware-bridge
pushd ${HOME}/carla-autoware-bridge
```

4. Clone Required Git Repositories
```shell
git clone https://github.com/autowarefoundation/autoware.git
pushd autoware
git switch -c build-2024.01 2024.01
mkdir -p ${HOME}/carla-autoware-bridge/autoware/src
pushd ${HOME}/carla-autoware-bridge/autoware/src
git clone https://github.com/TUMFTM/Carla_t2.git
```

### Autoware Environment
1. Create new Docker image from `ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64`. 
        This is required to run Autoware with CARLA Bridge with new Dockerfile content in command line mode.
```shell
pushd ${HOME}/carla-autoware-bridge/autoware
cat <<EOF > Dockerfile.autoware
FROM ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64
RUN sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key  -o /usr/share/keyrings/ros-archive-keyring.gpg
RUN echo "deb [arch=amd64 signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu jammy main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null
RUN sudo apt update -y && sudo apt install -y curl gnupg2 lsb-release

##FROM ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64
### Install additional dependencies if needed
###RUN apt-get update && apt-get install -y \
###    python3-pip \
###    python3-colcon-common-extensions \
###    && rm -rf /var/lib/apt/lists/*
### Set the working directory
###WORKDIR /home/autoware/autoware
### Copy the source code into the container
###COPY src/ /home/autoware/autoware/src/
### Set the entrypoint to bash
##RUN sudo apt update y && sudo apt install curl gnupg2 lsb-release && sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key  -o /usr/share/keyrings/ros-archive-keyring.gpg
##RUN echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null
##RUN sudo apt udpate -y
EOF

docker build -t autoware-humble-2024.01-cuda-amd64 \
    --build-arg BASE_IMAGE=ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64 \
    -f Dockerfile.autoware .
```
2. Run Autoware Container
* KETI Standard Environment
```shell
rocker --network=host --x11 --nvidia \
    -e RMW_IMPLEMENTATION=rmw_cyclonedds_cpp -e LIBGL_ALWAYS_SOFTWARE=1 \
    --volume ${HOME}/carla-autoware-bridge/ \
    --mode interactive \
    -- autoware-humble-2024.01-cuda-amd64 
```
* This command will start the Autoware environment with NVIDIA GPU support and X11 forwarding for GUI applications.
```shell
rocker --nvidia --x11 \
    --volume ~/carla-autoware-bridge/autoware:/home/autoware/autoware \
    --volume /tmp/.X11-unix:/tmp/.X11-unix \
    --env DISPLAY=$DISPLAY \
    ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64
```

2. Build Autoware
```shell
colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release
```
###

