#!/bin/bash
# Compila el efecto de halo contra la KWin instalada (hay que recompilar tras cada actualización de KWin).
set -e
cd "$(dirname "$0")"
mkdir -p build
M=/usr/lib/qt6/moc
INC="-I/usr/include/kwin -I. $(pkg-config --cflags Qt6Core Qt6Gui Qt6Quick Qt6Widgets Qt6DBus epoxy libdrm wayland-server) -I/usr/include/KF6/KConfigCore -I/usr/include/KF6/KConfig -I/usr/include/KF6/KCoreAddons -I/usr/include/KF6/KWindowSystem"
$M $INC halo.h -o build/moc_halo.cpp
$M $INC plugin.cpp -o build/plugin.moc
g++ -std=c++23 -O2 -fPIC -shared -DQT_NO_KEYWORDS -DVULKAN_HPP_NO_EXCEPTIONS=1 -DVULKAN_HPP_NO_SPACESHIP_OPERATOR=1 $INC -Ibuild \
    halo.cpp plugin.cpp build/moc_halo.cpp -o build/neongrid_halo.so \
    -lkwin $(pkg-config --libs Qt6Core Qt6Gui Qt6Quick epoxy) -lKF6CoreAddons -lKF6ConfigCore
echo "compilado: $(pwd)/build/neongrid_halo.so"
