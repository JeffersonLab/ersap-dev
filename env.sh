#!/bin/bash

# ERSAP runtime paths (not defined in Dockerfile)
export ERSAP_HOME=$(pwd)/ersap
export ERSAP_USER_DATA=$(pwd)/ersap-data

# CODA runtime
export CODA=`pwd`/coda
export CODA_BIN=${CODA}/${MACHINE}/bin
export CODA_LIB=${CODA}/${MACHINE}/lib

export PATH=${CODA_BIN}:${CODA}/common/bin:${ERSAP_HOME}/bin:${PATH}

# ROOT environment — uncomment if ROOT runtime vars are needed outside the compile stage
# source /rootlib/root/bin/thisroot.sh
