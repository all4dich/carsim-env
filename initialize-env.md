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

3. Download Required Docker Images
   ```shell
   docker pull tumgeka/carla-autoware-bridge:latest
   docker pull carlasim/carla :0.9.15
   docker pull ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64
   ```

4. Create and Change to the Working Directory. It's `${HOME}/carla-autoware-bridge` by default.
   ```shell
   mkdir -p ${HOME}/carla-autoware-bridge
   pushd ${HOME}/carla-autoware-bridge
   ```

5. Clone Required Git Repositories
   ```shell
   git clone https://github.com/autowarefoundation/autoware.git
   pushd autoware
   git switch -c build-2024.01 2024.01
   mkdir -p ${HOME}/carla-autoware-bridge/autoware/src
   pushd ${HOME}/carla-autoware-bridge/autoware/src
   git clone https://github.com/TUMFTM/Carla_t2.git
   ```

### Run Autoware environment
1. Create new Docker image from `ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64`. This is required to run Autoware with CARLA Bridge with new Dockerfile content in command line mode.

    ```shell
    pushd ${HOME}/carla-autoware-bridge/autoware
    cat <<EOF > Dockerfile.autoware
    FROM ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64
    RUN sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key  -o /usr/share/keyrings/ros-archive-keyring.gpg
    RUN echo "deb [arch=amd64 signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu jammy main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null
    RUN sudo apt update -y && sudo apt install -y curl gnupg2 lsb-release

    EOF

    docker build -t autoware-humble-2024.01-cuda-amd64 \
        --build-arg BASE_IMAGE=ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64 \
        -f Dockerfile.autoware .
    ```

2. Run Autoware Container and open a terminal in it.

    ```shell
    rocker --network=host --x11 --nvidia \
        -e RMW_IMPLEMENTATION=rmw_cyclonedds_cpp -e LIBGL_ALWAYS_SOFTWARE=1 \
        --volume ${HOME}/carla-autoware-bridge/:/carla-autoware-bridge \
        --mode interactive \
        -- autoware-humble-2024.01-cuda-amd64
    ```

3. Build Autoware ( in Autoware Container Terminal)
   ```shell
   # In Autoware Container Terminal
   cd /carla-autoware-bridge/autoware
   vcs import src < autoware.repos
   colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release
   ```

4. Downlaod Carla Town10 HD map
   ```shell
   pushd /carla-autoware-bridge/
   mkdir Town10/

   # Download the Town10 map from https://syncandshare.lrz.de/getlink/fiBgYSNkmsmRB28meoX3gZ and store it in the Town10 directory
   ```

5. Edit two files in `/carla-autoware-bridge/autoware/src`
   `launcher/autoware_launch/autoware_launch/launch/autoware.launch.xml`
   ` launcher/autoware_launch/autoware_launch/launch/components/tier4_localization_component.launch.xml`

   a. Create a patch file to modify the `autoware.launch.xml` and `tier4_localization_component.launch.xml` files.

      **<ins>/tmp/changes.patch</ins>**
      ```
      diff --git a/autoware_launch/launch/autoware.launch.xml b/autoware_launch/launch/autoware.launch.xml
      index 80822d0..fbee218 100644
      --- a/autoware_launch/launch/autoware.launch.xml
      +++ b/autoware_launch/launch/autoware.launch.xml
      @@ -68,7 +68,8 @@
             <arg name="sensor_model" value="$(var sensor_model)"/>
             <arg name="vehicle_id" value="$(var vehicle_id)"/>
             <arg name="launch_vehicle_interface" value="$(var launch_vehicle_interface)"/>
      -      <arg name="config_dir" value="$(find-pkg-share individual_params)/config/$(var vehicle_id)/$(var sensor_model)"/>
      +      <!-- <arg name="config_dir" value="$(find-pkg-share individual_params)/config/$(var vehicle_id)/$(var sensor_model)"/> -->
      +      <arg name="config_dir" value="$(find-pkg-share carla_t2_sensor_kit_description)/config"/>
           </include>
         </group>

      diff --git a/autoware_launch/launch/components/tier4_localization_component.launch.xml b/autoware_launch/launch/components/tier4_localization_component.launch.xml
      index 88b326b..953b002 100644
      --- a/autoware_launch/launch/components/tier4_localization_component.launch.xml
      +++ b/autoware_launch/launch/components/tier4_localization_component.launch.xml
      @@ -3,7 +3,9 @@
         <let name="loc_config_path" value="$(find-pkg-share autoware_launch)/config/localization"/>
         <arg name="pose_source" default="ndt" description="select pose_estimator: ndt, yabloc, eagleye"/>
         <arg name="twist_source" default="gyro_odom" description="select twist_estimator. gyro_odom, eagleye"/>
      -  <arg name="input_pointcloud" default="/sensing/lidar/top/pointcloud" description="The topic will be used in the localization util module"/>
      +  <!-- <arg name="input_pointcloud" default="/sensing/lidar/top/pointcloud" description="The topic will be used in the localization util module"/> -->
      +  <arg name="input_pointcloud" default="/sensor/lidar/front" description="The topic will be used in the localization util module"/>
      +  <arg name="lidar_container_name" default="/sensing/lidar/front/pointcloud_preprocessor/pointcloud_container" description="The target container to which lidar preprocessing nodes in localization be attached"/>

         <group>
           <include file="$(find-pkg-share tier4_localization_launch)/launch/localization.launch.xml">
      ```

   b. Apply the patch to the files in the Autoware Container Terminal
   ```shell
   pushd /carla-autoware-bridge/autoware/src/autoware_launch
   patch -p1 < /tmp/changes.patch
   ```

6. Build `autoware_launch` again
   ```shell
   # In Autoware Container Terminal
   cd /carla-autoware-bridge/autoware
   colcon build --packages-select autoware_launch
   ```

# Run CARLA Bridge environment
1. Launch Carsim carla simulator ( in the host terminal )

   ```shell
   docker run --privileged --gpus all --net=host -e DISPLAY=$DISPLAY carlasim/carla:0.9.15 /bin/bash ./CarlaUE4.sh -carla-rpc-port=1403
   ```

2. Launch Autoware Carla Bridge ( in the host terminal )

   ```shell
   docker run -it -e RMW_IMPLEMENTATION=rmw_cyclonedds_cpp --network host tumgeka/carla-autoware-bridge:latest
   # In the CARLA Bridge Container Terminal
   ros2 launch carla_autoware_bridge carla_aw_bridge.launch.py port:=1403 town:=Town10HD
   ```

   ```
   docker run -it -e RMW_IMPLEMENTATION=rmw_cyclonedds_cpp --network host tumgeka/carla-autoware-bridge:latest ros2 launch carla_autoware_bridge carla_aw_bridge.launch.py port:=1403 town:=Town10HD
   ```

3. Launch Autoware ( in the Autoware Container Terminal )
   If you terminated the Autoware Container Terminal created, run it again
   ```shell
       rocker --network=host --x11 --nvidia \
        -e RMW_IMPLEMENTATION=rmw_cyclonedds_cpp -e LIBGL_ALWAYS_SOFTWARE=0 \
        --volume ${HOME}/carla-autoware-bridge/:/carla-autoware-bridge \
        --mode interactive \
        -- autoware-humble-2025.01-cuda-amd64
   ```

   Launch Autoware
   ```shell
   pushd /carla-autoware-bridge/autoware && source install/setup.bash && ros2 launch autoware_launch e2e_simulator.launch.xml vehicle_model:=carla_t2_vehicle sensor_model:=carla_t2_sensor_kit map_path:=/carla-autoware-bridge/Town10
   ```

