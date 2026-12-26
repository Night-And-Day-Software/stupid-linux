# shellcheck shell=bash
# Sourced by native build and test runners. Both must assemble the same root.
layers=(build/utilities build/binutils-pass2 build/gcc-pass2)
case $1 in
    gettext) package=gettext-0.26 ;;
    bison) package=bison-3.8.2; layers+=(build/gettext) ;;
    perl) package=perl-5.42.0; layers+=(build/gettext build/bison) ;;
    python) package=Python-3.13.18; layers+=(build/gettext build/bison) ;;
    texinfo) package=texinfo-7.2; layers+=(build/gettext build/bison build/perl build/python) ;;
    util-linux) package=util-linux-2.41.1; layers+=(build/gettext build/bison build/perl build/python build/texinfo) ;;
    *) exit 2 ;;
esac
# Both values are consumed by the sourcing scripts.
# shellcheck disable=SC2034
readonly package layers
