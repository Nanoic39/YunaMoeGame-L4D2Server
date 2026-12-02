# 需要调整的配置
```bash
1. 修改 left4dead2/cfg/server.cfg.example 为 server.cfg，根据里面的中文说明调整配置
2. 修改 left4dead2/addons/sourcemod/configs/yuna_hostname.txt 内容为需要设置的服务器名称（支持中文）

```

# 说明信息
## 1. 数据组成
|名称|说明|
|---|:---|
| 生还者分数 |路程分数（Distance） + 奖励分数（Bonus）|
| 奖励分数 | 实际血量分数（HB） + 伤害分数（DB） + 药分（PB） |

# 部署指南（Ubuntu 24.04）
## 1. 在防火墙开放 `27015` 端口

## 2. 安装基础依赖
```bash
// 
add-apt-repository multiverse;
dpkg --add-architecture i386

// 更新 apt 源并安装 32 位服务端所需的依赖库、文件下载/压缩包处理工具、多重视窗管理程序
apt update
apt install -y lib32gcc-s1 lib32stdc++6
apt install -y curl wget tar
apt install -y screen
```

## 3. 安装SteamCMD
```bash
// 创建用户 "steam" ，避免直接使用 root 账户
sudo useradd -m steam       // 创建用户
sudo passwd steam           // 设置密码

// 使用 root 账户授予 "steam" 用户 sudo 权限
usermod -aG sudo steam

// 使用 "steam" 用户进行后续操作
su - steam 

// 安装SteamCMD
// 创建服务器文件夹并设置归属为"steam"
// 如果要开多个服最好每个服务单独安装SteamCMD及相关文件
// 否则可能报错
// 比如 YunaMoeGame 的对抗#1服所有文件放在 /YunaGame/L4D2/DK1 目录下
mkdir -p /<你要存放SteamCMD的路径>
cd /<你要存放SteamCMD的路径>
sudo chown -R steam:steam /<你要存放SteamCMD的路径>

// 下载 SteamCMD 并解压
curl -sqL "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz" -o steamcmd_linux.tar.gz

tar -xvzf steamcmd_linux.tar.gz
```

## 4. 登录 SteamCMD 并安装 L4D2 服务端
```bash
// 安装时间较长，最好在 screen 中进行操作
// 创建 screen 环境
screen -R download

// (在 download 的 screen 环境内进行操作)

cd /<你存放SteamCMD的路径>
./steamcmd.sh

// (等待基础内容下载完成，完成后会自动进入 SteamCMD 命令行)

// 配置服务安装位置（一定要在 login 之前）
force_install_dir </SteamCMD的路径/server>

// 登录 SteamCMD
login <steam账号>

// (输入密码)
// 如果有手机令牌需要在令牌登录，登录类型为 "Steam 客户端"

// 安装 L4D2 服务端
app_update 222860 validate

// 安装完成后会显示 Success! App '222860' fully installed.
// 随后直接退出 SteamCMD 即可

quit

```

## 5. 导入文件
将 `L4D2-Competitive-Rework` 内的文件覆盖到 `游戏安装路径(SteamCMD的路径/server)/left4dead2` 文件夹下

## 6. 启动 L4D2 服务端
```bash
// 创建 screen 环境
screen -R <自己创建可以辨识的名称>

// (在 screen 环境内进行操作)

cd <游戏安装路径(SteamCMD的路径/server)>
./srcds_run -game left4dead2 -port {要开放的端口} +map c2m1_highway -tickrate 128


```





