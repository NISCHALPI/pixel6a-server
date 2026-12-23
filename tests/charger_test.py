"""Compile the driver's real decision code against a simulated chip."""
import re,subprocess,sys
s=open(sys.argv[1]).read()
def fn(name):
    m=re.search(r'^static [^\n;]*\b'+name+r'\([^;{]*\)\n\{.*?^\}\n',s,re.S|re.M); assert m,name; return m.group(0)
def between(a,b): i=s.index(a); return s[i:s.index(b,i)]
defs="\n".join(re.findall(r'^#define (?:SAFE_|GUARD_).*$',s,re.M))
tables=between('/* Band i is','#define FOREACH_IRQ')
code='''
#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
typedef uint32_t u32; typedef uint8_t u8; typedef uint64_t u64;
#define min(a,b) ((a)<(b)?(a):(b))
#define div_u64(a,b) ((a)/(b))
#define READ_ONCE(x) (x)
#define WRITE_ONCE(x,v) ((x)=(v))
#define dev_info(...) 
#define dev_warn(...)
#define dev_err(...)
#define guard(x) (void)
#define msecs_to_jiffies(x) (x)
#define schedule_delayed_work(a,b) (void)(b)
#define container_of(p,t,m) the_chg
#define EINVAL 22
enum max77759_chgr_mode {MAX77759_CHGR_MODE_OFF=0,MAX77759_CHGR_MODE_BUCK_ON=4,MAX77759_CHGR_MODE_CHG_BUCK_ON=5,MAX77759_CHGR_MODE_OTG_BOOST_ON=0xA};
struct work_struct{int x;};
struct max77759_charger{enum max77759_chgr_mode mode; bool inhibit; bool guard_active; int guard_band,guard_tier; bool guard_no_reading; u32 fv_max_mv,cc_max_ua,design_uah; int guard_work; int lock; void*dev;} C,*the_chg=&C;
static int hw_mode,hw_fv,hw_cc,io_fail,no_read,T,UV; static bool allow_charge; static char guard_psy[]="b";
#define MAX77759_CHGR_REG_CHG_CNFG_00 0
#define MAX77759_CHGR_REG_CHG_CNFG_00_MODE 0
#define regmap_update_bits(m,r,k,v) (hw_mode=(v),0)
static int set_float_voltage_limit(struct max77759_charger*c,u32 v){if(io_fail)return -5;hw_fv=v;return 0;}
static int set_fast_charge_current_limit(struct max77759_charger*c,u32 v){if(io_fail)return -5;hw_cc=v;return 0;}
static int guard_read(int*d,int*u){if(no_read)return -19;*d=T;*u=UV;return 0;}
'''+defs+"\n"+tables+fn('charger_write_mode')+fn('charger_set_mode')+fn('guard_classify')+fn('guard_band_score')+fn('guard_next_band')+fn('guard_top_tier')+fn('guard_set_inhibit')+fn('guard_work_item')+'''
static void tick(void){struct work_struct w;guard_work_item(&w);}
static void boot(void){C=(struct max77759_charger){.inhibit=true,.guard_band=-2,.fv_max_mv=SAFE_FV_MAX_MV,.cc_max_ua=SAFE_CC_MAX_UA,.design_uah=4926000};hw_mode=5;hw_fv=4450;hw_cc=4000000;io_fail=no_read=0;allow_charge=false;T=250;UV=3800000;charger_set_mode(&C,0);C.mode=0;hw_mode=0;}
#define CHARGING (hw_mode==5)
int main(void){
 boot(); charger_set_mode(&C,5); assert(hw_mode==4);           /* before first guard pass */
 for(int i=0;i<50;i++){tick();assert(hw_mode==4);}              /* default: never charges */
 allow_charge=true; tick(); assert(CHARGING&&hw_fv==4000&&hw_cc<=SAFE_CC_MAX_UA);
 T=560;tick();assert(!CHARGING); T=300;tick();assert(CHARGING); /* hot, back */
 T=-10;tick();assert(!CHARGING); T=300;tick();assert(CHARGING); /* freezing */
 no_read=1;tick();assert(!CHARGING); no_read=0;tick();assert(CHARGING); /* sensor lost */
 io_fail=1;tick();assert(!CHARGING); io_fail=0;tick();assert(CHARGING);  /* limits not written */
 allow_charge=false;tick();assert(!CHARGING);                   /* permission withdrawn */
 long n=0; for(int t=-300;t<=900;t+=5)for(int u=2800;u<=4500;u+=50){boot();allow_charge=true;T=t;UV=u*1000;charger_set_mode(&C,5);tick();n++;
   if(CHARGING)assert(t>=0&&t<550&&hw_fv<=4000&&hw_cc>0&&hw_cc<=SAFE_CC_MAX_UA);}
 srand(1);boot();charger_set_mode(&C,5);for(int i=0;i<2000000;i++){T=rand()%1000-200;UV=(2800+rand()%1700)*1000;no_read=rand()%10==0;io_fail=rand()%10==0;allow_charge=rand()%2;tick();
   if(CHARGING)assert(allow_charge&&!no_read&&!io_fail&&T>=0&&T<550&&hw_fv<=4000&&hw_cc<=SAFE_CC_MAX_UA);}
 printf("PASS: %ld temperature/voltage cases + 2000000 random steps, caps %d mV %d uA\\n",n,SAFE_FV_MAX_MV,SAFE_CC_MAX_UA);}
'''
open('/tmp/t.c','w').write(code)
subprocess.run(['gcc','-O1','-w','-o','/tmp/t','/tmp/t.c'],check=True); sys.exit(subprocess.run(['/tmp/t']).returncode)
