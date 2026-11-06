#!/usr/bin/env bash
# System stats every 1.5 s
pt=0; pi=0
threads=$(getconf _NPROCESSORS_ONLN 2>/dev/null); [ -z "$threads" ] && threads=1

hwtemp=""
for hw in /sys/class/hwmon/hwmon*; do
  [ -r "$hw/name" ] || continue
  case "$(<"$hw/name")" in
    k10temp|zenpower|coretemp)
      [ -r "$hw/temp1_input" ] && hwtemp="$hw/temp1_input" && break ;;
  esac
done
br=$(brightnessctl -c backlight -m 2>/dev/null | awk -F, 'NR==1{gsub("%","",$4); print $4}'); [ -z "$br" ] && br=-1
while true; do
  # CPU
  read -r _ u ni sy idl io ir sq _ < /proc/stat
  tot=$((u+ni+sy+idl+io+ir+sq)); idle=$((idl+io))
  if [ "$pt" -ne 0 ]; then
    dt=$((tot-pt)); di=$((idle-pi))
    if [ "$dt" -gt 0 ]; then cpu=$(( (100*(dt-di))/dt )); else cpu=0; fi
  else cpu=0; fi
  pt=$tot; pi=$idle
  # RAM
  mt=$(awk '/MemTotal/{print $2}' /proc/meminfo)
  ma=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
  if [ -n "$mt" ] && [ "$mt" -gt 0 ]; then
    mu=$((mt-ma))
    mem=$(( (100*mu)/mt ))
  else
    mt=0; mu=0; mem=0
  fi
  # Battery / AC
  bat=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1); [ -z "$bat" ] && bat=-1
  ac=$(cat /sys/class/power_supply/A[CD]*/online 2>/dev/null | head -1); [ -z "$ac" ] && ac=0
  [ "$bat" -lt 0 ] && ac=1
  vol=-1; mut=0
  nl=0
  read -r du ds dsk < <(df -B1 --output=used,size,pcent / 2>/dev/null | tail -1)
  dsk=${dsk%%%}; [ -z "$du" ] && du=0; [ -z "$ds" ] && ds=0; [ -z "$dsk" ] && dsk=0

  temp=-1; tcpu=-1
  for zone in /sys/class/thermal/thermal_zone*; do
    [ -r "$zone/type" ] && [ -r "$zone/temp" ] || continue
    ztype=$(<"$zone/type")
    if [ "$ztype" = "x86_pkg_temp" ]; then temp=$(<"$zone/temp"); break; fi
    [ "$ztype" = "TCPU" ] && tcpu=$(<"$zone/temp")
  done
  [ "$temp" -lt 0 ] && temp=$tcpu
  if [ "$temp" -lt 0 ] && [ -n "$hwtemp" ]; then temp=$(<"$hwtemp"); fi

  load1=$(awk '{print $1}' /proc/loadavg)
  up=$(awk '{print int($1)}' /proc/uptime)
  echo "$cpu $mem $bat $ac $br $vol $mut $nl $dsk $mu $mt $du $ds $temp $load1 $up $threads"
  sleep 1.5
done
