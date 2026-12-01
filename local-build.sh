#!/bin/bash
# ============================================================
# 本机 Docker 编译 AX6 NSS + BTF 固件
# 在 ubuntu:22.04 容器内运行
# ============================================================
set -e

echo "════════════════════════════════════════════"
echo "  开始时间: $(date)"
echo "════════════════════════════════════════════"

# ---------- 1. 安装依赖 ----------
echo ""
echo "【1/6】安装编译依赖"
export DEBIAN_FRONTEND=noninteractive
export FORCE_UNSAFE_CONFIGURE=1
export TZ=Asia/Shanghai
apt-get update
apt-get install -y --no-install-recommends \
  ca-certificates build-essential clang flex bison g++ gawk \
  gettext git libncurses-dev libssl-dev python3 \
  python3-setuptools rsync swig unzip zlib1g-dev file wget patch subversion \
  bc ccache time 2>&1 | tail -5

echo "  ✅ 依赖安装完成"
clang --version | head -1
gcc --version | head -1

# ---------- 2. 克隆源码 ----------
echo ""
echo "【2/6】克隆 ImmortalWrt 源码"
git config --global http.sslCAInfo /etc/ssl/certs/ca-certificates.crt 2>/dev/null || true
export GIT_SSL_CAINFO=/etc/ssl/certs/ca-certificates.crt
cd /build
if [ ! -d openwrt ]; then
  git clone --depth 1 https://github.com/VIKINGYFY/immortalwrt.git openwrt
else
  echo "  源码已存在，跳过"
fi
cd openwrt

# ---------- 3. 应用配置 ----------
echo ""
echo "【3/6】应用自定义配置"
cp /work/AX6-IPQ/.config .config
cp -r /work/AX6-IPQ/files/. files/ 2>/dev/null || true
chmod +x /work/AX6-IPQ/diy.sh
echo "  ✅ .config 已复制"

# ---------- 4. feeds ----------
echo ""
echo "【4/6】更新 feeds"
./scripts/feeds update -a 2>&1 | tail -3
./scripts/feeds install -a 2>&1 | tail -3

# ---------- 5. diy.sh ----------
echo ""
echo "【5/6】执行 diy.sh（拉取额外插件）"
cd /build/openwrt
bash /work/AX6-IPQ/diy.sh 2>&1 | tail -10 || echo "  ⚠️ diy.sh 有部分失败，继续"

# ---------- 6. 编译 ----------
echo ""
echo "【6/6】开始编译（这一步最久）"
make defconfig 2>&1 | tail -5
echo "  defconfig 完成，开始 make..."
make -j8 2>&1 | tail -20

echo ""
echo "════════════════════════════════════════════"
echo "  编译完成: $(date)"
echo "  输出目录: /build/openwrt/bin/targets/qualcommax/ipq807x/"
ls -lh /build/openwrt/bin/targets/qualcommax/ipq807x/ 2>/dev/null | grep -iE "ax6|\.bin|\.ubi" | head -10
echo "════════════════════════════════════════════"
