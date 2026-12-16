#!/bin/sh
set -eu

bootstrap() {
    python event_meta.py --refresh --download 90 &&
    python context_cn.py --refresh &&
    python campaigns.py --refresh &&
    python collect.py --import-cache ../cache --history 90 --recent 28 &&
    python model.py &&
    test -s outputs/model.joblib
}

while [ ! -s outputs/model.joblib ]; do
    echo "Initializing CN forecast data and model"
    bootstrap && break
    echo "Forecast initialization failed. Retrying in 5 minutes." >&2
    sleep 300
done
exec python server.py
