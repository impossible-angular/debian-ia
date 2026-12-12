#!/usr/bin/env bash

set -euo pipefail
clear

echoG "##########  Mount device and enable automount on startup #############"
FSTAB="/etc/fstab"

lsblk -e 7,11 -o NAME,TYPE,SIZE,FSTYPE,MOUNTPOINT,MODEL

echoB "Enter the device to mount. For example: [/dev/sdb1]"
read -r -p "Mount device: " MOUNT_DEVICE
if [ -z "${MOUNT_DEVICE}" ]; then
  echoR "Please provide mount device."
  exit
fi
if findmnt -rno TARGET -S "${MOUNT_DEVICE}" > /dev/null; then
  echoR "Device ${MOUNT_DEVICE} is already mounted."
  lsblk "${MOUNT_DEVICE}"
  exit
fi

echo -e " You chose: ${GREEN}[${MOUNT_DEVICE}]${NC}"
lsblk -P -o NAME,TYPE,SIZE,FSTYPE,PTTYPE "${MOUNT_DEVICE}"

MOUNT_ID=$(blkid "${MOUNT_DEVICE}" | awk -F'"' '{print $2}')
echo -e " Your device ID is: ${GREEN}[${MOUNT_ID}]${NC}"

echoB "Enter the path to mount your [${MOUNT_DEVICE}] device. For example: [/media/hdd-8T-3]"
read -r -p "Mount path: " MOUNT_PATH
if [ -z "${MOUNT_PATH}" ]; then
  echoR "Please provide mount path."
  exit
fi

# if dir does not exist
if [ ! -d "${MOUNT_PATH}" ]
then
  echoR "Directory ${MOUNT_PATH} does not exists."
  read -r -p "Do you want to create it [Y/n] :" YES_NO
      [ ! "${YES_NO^^}" = 'Y' ] && echoR "Answer no! Script canceled!" && exit
  mkdir -p "${MOUNT_PATH}"
  echoG "Created - ${MOUNT_PATH}"
fi
# if already mounted
if mountpoint -q "${MOUNT_PATH}"; then
  echoR "Directory ${MOUNT_PATH} already has a device mounted."
  exit
fi

echoG "Mount ${MOUNT_DEVICE} to ${MOUNT_PATH}"
mount "${MOUNT_DEVICE}" "${MOUNT_PATH}"

echoG "Mount entry will be added to /etc/fstab."
read -r -p "Optional comment (press Enter to skip): " COMMENT

{
  echo "# ${COMMENT}"
  echo "# $(lsblk -P -o NAME,TYPE,SIZE,FSTYPE,PTTYPE,MOUNTPOINT "${MOUNT_DEVICE}")"
  echo "UUID=$MOUNT_ID $MOUNT_PATH ext4 defaults,nofail,nosuid,nodev 0 2"
} >> "${FSTAB}"
echoG "Mount entry written to /etc/fstab. Press Enter to view."
read -r

nano $FSTAB