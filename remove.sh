#!/bin/bash

CONT_NAME="duckcount_alpha0.2"
sudo docker stop $CONT_NAME
sudo docker rmi $CONT_NAME
sudo docker rm $CONT_NAME