#!/bin/bash
set -e

# 변수 설정
GRIDAPPSD_BASE_VERSION=":develop"
TIMESTAMP=$(date +%s)
TEMP_DIR="/tmp/gridappsd_build"

# 현재 스크립트가 위치한 디렉토리 경로 구하기
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 작업 경로를 스크립트 위치 기준으로 설정
BUILD_DIR="${SCRIPT_DIR}/build"
WORKDIR="${BUILD_DIR}/gridappsd"
OPENDSS_DIR="${WORKDIR}/opendss"

mkdir -p "${OPENDSS_DIR}/bin"
mkdir -p "${OPENDSS_DIR}/lib"
mkdir -p "$WORKDIR/services"
mkdir -p "$WORKDIR/lib"
mkdir -p "$WORKDIR/applications"

#############################################
# 0. run.bnd.jar 빌드
#############################################
$SCRIPT_DIR/gradlew build -x test
$SCRIPT_DIR/gradlew runbundles -Pbndrun='gov.pnnl.goss.gridappsd/run.bnd.bndrun'
$SCRIPT_DIR/gradlew export -Pbndrun='gov.pnnl.goss.gridappsd/run.bnd.bndrun'


#############################################
# 1. gridappsd-sensor-simulator 설치
#############################################
if [ ! -d ${TEMP_DIR} ]; then mkdir ${TEMP_DIR}; fi
cd ${TEMP_DIR}
git clone https://github.com/GRIDAPPSD/gridappsd-sensor-simulator -b develop
cd gridappsd-sensor-simulator
pip3 install -r requirements.txt
mkdir -p $WORKDIR/services/gridappsd-sensor-simulator
rm -rf .git
cp -r * $WORKDIR/services/gridappsd-sensor-simulator
cp $WORKDIR/services/gridappsd-sensor-simulator/sensor_simulator.config $WORKDIR/services/
rm -rf /root/.cache/pip/wheels
cd /
rm -rf ${TEMP_DIR}

#############################################
# 2. gridappsd-voltage-violation 설치
#############################################
mkdir ${TEMP_DIR}
cd ${TEMP_DIR}
git clone https://github.com/GRIDAPPSD/gridappsd-voltage-violation -b develop
cd gridappsd-voltage-violation
mkdir -p $WORKDIR/services/gridappsd-voltage-violation
rm -rf .git
cp -r * $WORKDIR/services/gridappsd-voltage-violation
cp $WORKDIR/services/gridappsd-voltage-violation/voltage-violation.config $WORKDIR/services/
cd /
rm -rf ${TEMP_DIR}

#############################################
# 3. gridappsd-dnp3 설치
#############################################
mkdir ${TEMP_DIR}
cd ${TEMP_DIR}
git clone https://github.com/GRIDAPPSD/gridappsd-dnp3 -b develop
cd gridappsd-dnp3
mkdir -p $WORKDIR/services/gridappsd-dnp3
rm -rf .git
cp -r dnp3/* $WORKDIR/services/gridappsd-dnp3
cp $WORKDIR/services/gridappsd-dnp3/dnp3.config $WORKDIR/services/
cd /
rm -rf ${TEMP_DIR}

#############################################
# 4. gridappsd-alarms 설치
#############################################
mkdir ${TEMP_DIR}
cd ${TEMP_DIR}
git clone https://github.com/GRIDAPPSD/gridappsd-alarms -b develop
cd gridappsd-alarms
mkdir -p $WORKDIR/services/gridappsd-alarms
rm -rf .git
cp -r * $WORKDIR/services/gridappsd-alarms
cp $WORKDIR/services/gridappsd-alarms/gridappsd-alarms.config $WORKDIR/services/
cd /
rm -rf ${TEMP_DIR}

#############################################
# 5. topology-processor 설치
#############################################
mkdir ${TEMP_DIR}
cd ${TEMP_DIR}
git clone https://github.com/GRIDAPPSD/topology-processor -b main gridappsd-topology-background-service
cd gridappsd-topology-background-service
mkdir -p $WORKDIR/services/gridappsd-topology-background-service
rm -rf .git
cp -r * $WORKDIR/services/gridappsd-topology-background-service
cp $WORKDIR/services/gridappsd-topology-background-service/topo_background.config $WORKDIR/services/
cd /
rm -rf ${TEMP_DIR}

#############################################
# 6. gridappsd-toolbox 설치
#############################################
mkdir ${TEMP_DIR}
cd ${TEMP_DIR}
git clone https://github.com/GRIDAPPSD/gridappsd-toolbox -b main
cd gridappsd-toolbox
mkdir -p $WORKDIR/services/gridappsd-toolbox
rm -rf .git
cp -r * $WORKDIR/services/gridappsd-toolbox
cp $WORKDIR/services/gridappsd-toolbox/static-ybus/gridappsd-static-ybus-service.config $WORKDIR/services/
cp $WORKDIR/services/gridappsd-toolbox/dynamic-ybus/gridappsd-dynamic-ybus-service.config $WORKDIR/services/
cd /
rm -rf ${TEMP_DIR}

#############################################
# 7. distributed-ybus-service 설치
#############################################
mkdir ${TEMP_DIR}
cd ${TEMP_DIR}
git clone https://github.com/GRIDAPPSD/gridappsd-distributed-static-ybus-service.git -b main
cd gridappsd-distributed-static-ybus-service
mkdir -p $WORKDIR/services/gridappsd-distributed-static-ybus-service
rm -rf .git
cp -r * $WORKDIR/services/gridappsd-distributed-static-ybus-service
cp $WORKDIR/services/gridappsd-distributed-static-ybus-service/gridappsd-distributed-static-ybus-service.config $WORKDIR/services/
cd /
rm -rf ${TEMP_DIR}

#############################################
# 8. 서비스 및 실행 스크립트 복사
#############################################
cp -r $SCRIPT_DIR/services/. $WORKDIR/services/
cp -r $SCRIPT_DIR/gov.pnnl.goss.gridappsd/conf $WORKDIR/conf
cp $SCRIPT_DIR/entrypoint.sh $WORKDIR/entrypoint.sh
cp $SCRIPT_DIR/requirements.txt $WORKDIR/requirements.txt
chmod +x $WORKDIR/entrypoint.sh

cp $SCRIPT_DIR/run-gridappsd.sh $WORKDIR/run-gridappsd.sh
chmod +x $WORKDIR/run-gridappsd.sh

# opendss 실행파일 및 라이브러리 -> TODO:윈도우용 opendss exe, dll 파일을 찾아야 함.
#cp "$SCRIPT_DIR/opendss/opendsscmd.exe" "${OPENDSS_DIR}/bin/"
#cp "$SCRIPT_DIR/opendss/liblinenoise.dll" "${OPENDSS_DIR}/lib/"
#cp "$SCRIPT_DIR/opendss/libklusolve.dll" "${OPENDSS_DIR}/lib/"


# jar 파일 복사
mkdir -p "$WORKDIR/lib"
cp $SCRIPT_DIR/gov.pnnl.goss.gridappsd/generated/distributions/executable/run.bnd.jar $WORKDIR/lib/run.bnd.jar

#############################################
# 9. 파이썬 requirements 설치 (파이썬 버전 3.11 이상 필요)
#############################################
cd $WORKDIR
python -m venv venv
source venv/Scripts/activate
python -m pip install --upgrade pip
pip install --pre -r $WORKDIR/requirements.txt
pip install -r $WORKDIR/services/fncsgossbridge/requirements.txt
echo "Python environment setup complete!"

#############################################
# 10. 빌드 버전 기록
#############################################
echo $TIMESTAMP > $WORKDIR/buildversion.txt

#############################################
# 11. 사용자/권한 설정
#############################################

# DB 접속 설정 (필요 시 MySQL 접속정보 저장)
cat <<EOF > "$WORKDIR/db_config.ini"
[client]
user=gridappsd
password=gridappsd1234
database=gridappsd
host=127.0.0.1
port=3306
EOF

echo "Log folder created and DB config file written to $WORKDIR/db_config.ini"
mkdir -p $WORKDIR/log

#############################################
# 12. 엔트리포인트 스크립트 실행
#############################################
$WORKDIR/entrypoint.sh gridappsd
echo "Build complete."

