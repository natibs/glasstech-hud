# Detect the renderer once during installation. No polling in individual widgets.
gt_motion_profile() {
  case "${GLASSTECH_REDUCED_MOTION:-auto}" in
    1) echo reduced; return 0 ;;
    0) echo full; return 0 ;;
  esac
  local info
  info=$(gdbus call --session --dest org.kde.KWin --object-path /KWin \
    --method org.kde.KWin.supportInformation 2>/dev/null ||
    qdbus6 org.kde.KWin /KWin supportInformation 2>/dev/null ||
    qdbus-qt6 org.kde.KWin /KWin supportInformation 2>/dev/null) || info=""
  if grep -Eiq 'llvmpipe|softpipe|swrast|software rasterizer|compositing type: qpainter' <<<"$info"; then echo reduced
  elif grep -iq virgl <<<"$info"; then echo virtual
  else echo full; fi
}

gt_configure_motion() {
  local data=$1 reduced=false interval=80 ui profile
  profile=$(gt_motion_profile)
  case "$profile" in
    reduced) reduced=true; interval=0 ;;
    virtual) reduced=true; interval=250 ;;
  esac
  echo "GlassTech motion profile: $profile"
  for ui in "$data"/plasma/{wallpapers/org.glasstech.animated,plasmoids/org.glasstech.{clockring,sysgauges,netgraph}}/contents/ui; do
    printf 'var reduced = %s;\nvar frameMs = %s;\n' "$reduced" "$interval" > "$ui/Motion.js"
  done
}
