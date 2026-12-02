#!/bin/sh

print_line() {
    banner_width=80
    text_len=${#1}
    
    prefix_indent=$(( (banner_width - text_len) / 2 ))
    suffix_indent=$(( banner_width - text_len - prefix_indent ))
    
    prefix=''
    for _ in $(seq 1 $prefix_indent); do
        prefix="${prefix} "
    done
    
    suffix=''
    for _ in $(seq 1 $suffix_indent); do
        suffix="${suffix} "
    done
    
    echo "${prefix}${1}${suffix}"    
}

# Use the environment variable BUILD_VERSION if available, otherwise use RAPYDO_VERSION
VERSION=${BUILD_VERSION:-${RAPYDO_VERSION:-"2.4"}}
BUILD_VERSION_LINE=$(print_line "Build Version: ${VERSION}")

# Execute the service-specific print_versions.sh script if it exists
if [ -f "/etc/print_versions.sh" ]; then
    SERVICE_VERSIONS=$(/bin/sh /etc/print_versions.sh 2>&1)
    SERVICE_VERSIONS_LINE=$(print_line "${SERVICE_VERSIONS}")
else
    SERVICE_VERSIONS_LINE=""
fi

printf "
 ╔════════════════════════════════════════════════════════════════════════════════╗
 ║                                                                                ║
 ║  ███╗   ███╗███████╗████████╗███████╗ ██████╗       ██╗  ██╗██╗   ██╗██████╗   ║
 ║  ████╗ ████║██╔════╝╚══██╔══╝██╔════╝██╔═══██╗      ██║  ██║██║   ██║██╔══██╗  ║
 ║  ██╔████╔██║█████╗     ██║   █████╗  ██║   ██║█████╗███████║██║   ██║██████╔╝  ║
 ║  ██║╚██╔╝██║██╔══╝     ██║   ██╔══╝  ██║   ██║╚════╝██╔══██║██║   ██║██╔══██╗  ║
 ║  ██║ ╚═╝ ██║███████╗   ██║   ███████╗╚██████╔╝      ██║  ██║╚██████╔╝██████╔╝  ║
 ║  ╚═╝     ╚═╝╚══════╝   ╚═╝   ╚══════╝ ╚═════╝       ╚═╝  ╚═╝ ╚═════╝ ╚═════╝   ║
 ║${BUILD_VERSION_LINE}║
"

# Add the service version if available
if [ -n "${SERVICE_VERSIONS_LINE}" ]; then
    printf " ║${SERVICE_VERSIONS_LINE}║\n"
fi

printf " ╚════════════════════════════════════════════════════════════════════════════════╝
"