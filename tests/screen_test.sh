# In the pixel6a-screen container. Memory checking on: names on the air come from strangers.
set -e; cd /repo/screen
gcc -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined -Wno-unused-function -Wno-format-truncation -I/usr/include/stb -Wa,-I/repo/screen/assets -o /tmp/t ../tests/screen_test.c draw.c assets.S -lm
/tmp/t & a=$!
# the program the phone really gets, on an emulated ARM processor, must draw the same picture
printf 'step=1 Ready\nview=boot\nafter=home\nclock=10:42\ndate=x\nusb=ssh\n' > /tmp/in
qemu-aarch64 /repo/work/screen/pixel-screen --picture /tmp/arm.ppm /tmp/in 3 & b=$!
/repo/work/screen/pixel-screen-host --picture /tmp/pc.ppm /tmp/in 3; wait $b
python3 -c "
a,b=open('/tmp/arm.ppm','rb').read(),open('/tmp/pc.ppm','rb').read(); assert len(a)==len(b)==7776017
far=sum(1 for x,y in zip(a[::7],b[::7]) if abs(x-y)>12); assert far<200 and max(a[17:])>200,far; print('ok   ARM build draws the same picture')"
wait $a
