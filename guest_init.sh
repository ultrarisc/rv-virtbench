#!/bin/sh

mkdir -p result

rm -r ~/.lkvm/*
for guest in oneguest pause_resume test1 test2 test3 test4 test5 test6 test7 test8 test9 test10 test11 test12 test13 test14 test15 test16; do
    echo "./lkvm-static setup $guest"
    ./lkvm-static setup "$guest"
done
