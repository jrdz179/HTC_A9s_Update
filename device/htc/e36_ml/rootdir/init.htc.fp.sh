#! /system/bin/sh

mode=$(cat system/etc/fp_mode)

if [ $mode == "fpc" ]
then
   setprop ro.hardware.fingerprint fpc
   echo "ro.hardware.fingerprint = fpc"
elif [ $mode == "idex" ]
then
    setprop ro.hardware.fingerprint idex
    echo "ro.hardware.fingerprint = idex"
else
    a1=$(cat sys/devices/fp_interrupt/id_pin)
       
   if [ $a1 == "1" ]
   then
       setprop ro.hardware.fingerprint idex
       echo "ro.hardware.fingerprint = idex"
   else
       setprop ro.hardware.fingerprint fpc
       echo "ro.hardware.fingerprint = fpc"
   fi
fi
