#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"
WORKDIR="${BUILD_DIR}/gridappsd"


echo " "
if [ "$1" = "version" -o "$1" = "-v" -o "$1" = "--version" ]; then
  if [ -f $WORKDIR/buildversion.txt ]; then
    echo -n "version: "
    cat $WORKDIR/buildversion.txt
  else
    echo "Error: can't find version"
  fi
  echo " "
  exit 0
fi

# Setup the path for running the gridappsd framework
export PATH=$WORKDIR/services/fncsgossbridge/service:$PATH

# clean up log files
if [ -d $WORKDIR/log ]; then
  /bin/rm -rf $WORKDIR/log/* 2 > /dev/null
fi

JAVA_OPTIONS=""
if [ "${AUTOSTART:-0}" != "0" ]; then
  JAVA_OPTIONS=" -Dgosh.args=--nointeractive "
fi

# If the DEBUG environmental variable is set and is not 0
# then expose the port for remote debugging.
if [ "${DEBUG:-0}" != "0" ]; then
	java ${JAVA_OPTIONS} -agentlib:jdwp=transport=dt_socket,server=y,address=8000,suspend=n -jar lib/run.bnd.jar
else
	java ${JAVA_OPTIONS} -Dorg.osgi.service.http.port=8888 -jar lib/run.bnd.jar
fi
