#!/usr/bin/env bash

#Author: Rob Lawton
#Version: 1.3
#Date: 08-Aug-2023
#Usage: Help mounting encrypted things without as much typing.  
#Note: Wrap in a script to make it require even less typing.

#set constants
set -eo pipefail
RED='\033[0;31m';
GREEN='\033[0;32m';


function helper()
	{
	echo -e "$RED""Error State :: ${#}"
	echo -e "$RED""-----------------------------------------------------------------------"
	echo -e "$GREEN""Note - first parameter 'u' or 'm' is not case sensitive)."                 
	echo -e "$RED""-----------------------------------------------------------------------"
	echo -e "$GREEN""If you want to mount:"
	echo -e "$GREEN""Param 1.  m"
	echo -e "$GREEN""Param 2.  Location of encrypted file to be mounted"
	echo -e "$GREEN""Param 3.  Mount-point to use"    
	echo -e "$GREEN""Param 4.  Cryptsetp specific mount command - WRAP IN QUOTES."
	echo -e "$GREEN""          If using truecrypt then do not pass a param 4." 
	echo
	echo -e "$GREEN""          Example for mount param 4 for mounting a LUKS encrypted drive:" 
	echo -e "$GREEN""          \"cryptsetup open /dev/sdb1 wddata\""
	echo -e "$RED""-----------------------------------------------------------------------"
	echo -e "$GREEN""If you want to unmount:"
	echo -e "$GREEN""Param 1.  u"
	echo -e "$GREEN""(No other params are required)."
	echo -e "$RED""-----------------------------------------------------------------------"
	echo -e "$GREEN""Examples:"
	echo -e "$GREEN""To mount Trucerypt encrypted file 'secrets' to '/media/crypt-mounted':"
	echo -e "$GREEN""sudo $1 m /home/user/secrets /media/crypt-mounted/"
	echo
	echo -e "$GREEN""To umount encrypted file 'secrets':"
	echo -e "$GREEN""sudo $1 u"
	echo -e "$RED""-----------------------------------------------------------------------"
	exit 1
	}

#functions
function mounter()
	{
	echo -e "$GREEN""Mounting..."

#assign to vars to make support future reading
cryptfile=$1
mpoint=$2
exec=$3
freeloop=$4

	# check if both mount point and encrypted source exist
	if [ ! -f $cryptfile ]; then
		echo -e "$RED""Error!  Cannot locate encrypted source - [$cryptfile]."
		exit 1
	fi

	if [ ! -d $2 ]; then
		echo -e "$RED""Error!  Cannot locate supplied mount location - [$mpoint]."
		exit 1
	fi			

	#mount encrypted to loop device
	losetup $freeloop $cryptfile;

	#execute cryptsetup
	command $3

	if [ ! -L /dev/mapper/tmpcryptcontainer ]; then
		echo -e "$RED""Error mounting encrypted data source to loop device:""$ldfree"
		echo -e "$RED""Handing back the loop device:""$ldfree"
		# free-up the loop device
		losetup -d $ldfree
		exit 1
	fi

	#mount
	mount -o rw /dev/mapper/tmpcryptcontainer $mpoint
	}

function unmounter
	{
	echo -e "$GREEN""Unmounting..."
	umount /dev/mapper/tmpcryptcontainer
	ResultVal="$(cryptsetup status tmpcryptcontainer | grep device)"
	TingTing=${ResultVal##*/}
	cryptsetup --type tcrypt close tmpcryptcontainer
	losetup -d /dev/$TingTing
	}

#begin
scriptname=$(basename "$0")

#check sudo/root
id=$(whoami);
if [ "x$(id -u)" != x0 ]; then
    echo -e "$GREEN" "--------------------------------"
    echo -e "$RED" "You need to run as root user."
    echo -e "$RED" "  Execute again with 'sudo'."
    echo -e "$GREEN" "--------------------------------"
    exit 1
fi

# check if at least 1 param is supplied (Action)
if [ "$#" = 0 ]; then
	helper $scriptname
fi

#process and validate param 1
if [[ "$1" == "M" || "$1" == "m" ]]; then
	ldfree=$(sudo losetup -f)
	echo -e "$GREEN""Using loop device:""$ldfree"
	if [ "$#" = 4 ]; then
		execcommand=$4
	elif [ "$#" = 3 ]; then
		execcommand="cryptsetup --type tcrypt open $ldfree tmpcryptcontainer"
		mounter $2 $3 "$execcommand" "$ldfree"
		echo -e "$GREEN""------------"
		echo -e "$GREEN""-[Finished]-"
		echo -e "$GREEN""------------"
		echo -e "$GREEN""See:""$3"

	else
		echo -e "$RED""Need params"
		helper $scriptname
	fi
elif [[ "$1" == "U" || "$1" == "u" ]]; then
	#check it is mounted before attempting to unmount
	if mount | grep /dev/mapper/tmpcryptcontainer > /dev/null; then
    	echo -e "$GREEN""Unmounting..."
    	unmounter
	else
    	echo -e "$RED""Nothing mounted to unmount"
    	exit 1
	fi
else
	echo -e "$RED""First param must be 'm' or 'u'"
	helper $scriptname
fi

exit 0
