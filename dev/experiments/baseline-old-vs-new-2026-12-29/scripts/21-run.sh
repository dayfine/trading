#!/bin/sh
# 21-run: traces of the largest one-sided trades -> 21-trace.out
b=$(dirname "$0"); : > $b/21-trace.out
while read -r s d; do echo "=== $s $d"; sh $b/21-trace.sh $s $d; done >> $b/21-trace.out <<'LIST'
APPS 2020-06-12
MSTR 2020-09-18
ADMA 2023-08-18
CLS 2023-06-30
NFLX 2010-02-12
LAD 2012-08-10
FOSL 2010-08-13
SKX 2014-03-07
GDI1 2005-08-12
SGEN 2019-10-11
WING 2017-05-12
VTIQ 2020-03-13
TRGT 2009-07-31
OGZPY 2004-09-17
LQDT 2020-08-28
HURN 2006-03-10
HURN 2006-02-24
VICR 2021-07-23
LGND 2012-12-14
LIST
