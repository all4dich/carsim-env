1. Install Required Packages
```shell
# System Package
sudo apt update -y
sudo apt install -y \
     nvidia-container-toolkit

# Python Packages
pip3 install rocker
````

2. Download Required Docker Images
```shell
docker pull tumgeka/carla-autoware-bridge:latest
docker pull carlasim/carla :0.9.15
docker pull ghcr.io/autowarefoundation/autoware:humble-2024.01-cuda-amd64 
```

3. Clone the Repository
```shell
git clone https ://github.com/autowarefoundation/autoware.git
git clone https ://github.com/TUMFTM/Carla_t2.git