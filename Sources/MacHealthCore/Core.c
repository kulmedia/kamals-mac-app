#include "MacHealthCore.h"
#include <mach/mach.h>
#include <libproc.h>
#include <IOKit/IOKitLib.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
int mm_cpu(MMCPU *out) {
 host_cpu_load_info_data_t v; mach_msg_type_number_t n=HOST_CPU_LOAD_INFO_COUNT;
 mach_port_t host=mach_host_self(); kern_return_t r=host_statistics(host,HOST_CPU_LOAD_INFO,(host_info_t)&v,&n); mach_port_deallocate(mach_task_self(),host);
 if(r!=KERN_SUCCESS)return 0; out->user=v.cpu_ticks[CPU_STATE_USER];out->system=v.cpu_ticks[CPU_STATE_SYSTEM];out->idle=v.cpu_ticks[CPU_STATE_IDLE];out->nice=v.cpu_ticks[CPU_STATE_NICE];return 1;
}
int mm_memory(MMMemory *out) {
 vm_statistics64_data_t v; mach_msg_type_number_t n=HOST_VM_INFO64_COUNT; vm_size_t p=0; mach_port_t host=mach_host_self();
 kern_return_t r=host_statistics64(host,HOST_VM_INFO64,(host_info64_t)&v,&n);host_page_size(host,&p);mach_port_deallocate(mach_task_self(),host);
 if(r!=KERN_SUCCESS||!p)return 0;
 out->active=(uint64_t)v.active_count*p;out->inactive=(uint64_t)v.inactive_count*p;out->wired=(uint64_t)v.wire_count*p;out->compressed=(uint64_t)v.compressor_page_count*p;out->free=(uint64_t)v.free_count*p;out->speculative=(uint64_t)v.speculative_count*p;out->purgeable=(uint64_t)v.purgeable_count*p;return 1;
}
int mm_processes(MMProcess *out,int capacity) {
 int bytes=proc_listpids(PROC_ALL_PIDS,0,NULL,0);if(bytes<=0)return -1;
 int *pids=calloc(1,(size_t)bytes+4096);if(!pids)return -1;
 int n=proc_listpids(PROC_ALL_PIDS,0,pids,bytes+4096)/sizeof(int), count=0;
 for(int i=0;i<n&&count<capacity;i++) { if(pids[i]<=0)continue;
 struct proc_taskinfo t; struct proc_bsdinfo b;
 if(proc_pidinfo(pids[i],PROC_PIDTASKINFO,0,&t,sizeof(t))!=sizeof(t))continue;
 if(proc_pidinfo(pids[i],PROC_PIDTBSDINFO,0,&b,sizeof(b))!=sizeof(b))continue;
 MMProcess *v=&out[count++];memset(v,0,sizeof(*v));v->pid=pids[i];v->start=b.pbi_start_tvsec*1000000ULL+b.pbi_start_tvusec;v->cpu=t.pti_total_user+t.pti_total_system;v->resident=t.pti_resident_size;
 proc_name(pids[i],v->name,sizeof(v->name));
 }
 free(pids);return count;
}
// Read-only AppleSMC user-client protocol. There is deliberately no write command.
typedef struct { uint8_t major,minor,build,reserved; uint16_t release; } Version;
typedef struct { uint16_t version,length;uint32_t cpu,gpu,memory; } PLimit;
typedef struct { uint32_t size,type;uint8_t attributes; } KeyInfo;
typedef struct { uint32_t key; Version version; PLimit limit; KeyInfo info; uint8_t result,status,command;uint32_t data;uint8_t bytes[32]; } SMCData;
_Static_assert(sizeof(SMCData)==80,"SMC ABI size");
static io_connect_t connection=0;
static uint32_t four(const char *s){ return ((uint32_t)(uint8_t)s[0]<<24)|((uint32_t)(uint8_t)s[1]<<16)|((uint32_t)(uint8_t)s[2]<<8)|(uint8_t)s[3]; }
static int call(SMCData *in,SMCData *out){size_t size=sizeof(*out);memset(out,0,sizeof(*out));return connection&&IOConnectCallStructMethod(connection,2,in,sizeof(*in),out,&size)==KERN_SUCCESS&&size==sizeof(*out)&&out->result==0;}
int mm_smc_open(void) {
#if defined(__x86_64__)
 if(connection)return 1;io_service_t service=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("AppleSMC"));if(!service)return 0;
 kern_return_t r=IOServiceOpen(service,mach_task_self(),0,&connection);IOObjectRelease(service);if(r!=KERN_SUCCESS)connection=0;return connection!=0;
#else
 return 0;
#endif
}
void mm_smc_close(void){if(connection)IOServiceClose(connection);connection=0;}
double mm_decode(const char *type,const unsigned char *b,unsigned n){
 if(!strncmp(type,"sp78",4)&&n==2)return (double)(int16_t)((b[0]<<8)|b[1])/256.;
 if(!strncmp(type,"fpe2",4)&&n==2)return (double)((b[0]<<8)|b[1])/4.;
 if(!strncmp(type,"flt ",4)&&n==4){float f;memcpy(&f,b,4);return isfinite(f)?f:NAN;}
 if(!strncmp(type,"ui8 ",4)&&n==1)return b[0];
 if(!strncmp(type,"ui16",4)&&n==2)return (b[0]<<8)|b[1];
 if(!strncmp(type,"ui32",4)&&n==4)return ((uint32_t)b[0]<<24)|((uint32_t)b[1]<<16)|((uint32_t)b[2]<<8)|b[3];
 return NAN;
}
double mm_smc_read(const char *key){if(!key||strlen(key)!=4)return NAN;SMCData in={0},out={0};in.key=four(key);in.command=9;if(!call(&in,&out)||out.info.size>32)return NAN;in.info=out.info;in.command=5;if(!call(&in,&out))return NAN;char type[5]={(char)(in.info.type>>24),(char)(in.info.type>>16),(char)(in.info.type>>8),(char)in.info.type,0};return mm_decode(type,out.bytes,in.info.size);}
int mm_smc_key_count(void){double n=mm_smc_read("#KEY");return isfinite(n)&&n>0&&n<10000?(int)n:0;}
int mm_smc_key_at(int index,char *key){SMCData in={0},out={0};in.command=8;in.data=index;if(!call(&in,&out))return 0;key[0]=out.key>>24;key[1]=out.key>>16;key[2]=out.key>>8;key[3]=out.key;key[4]=0;return 1;}
#include <cups/cups.h>
#include <stdio.h>
#include <sys/socket.h>
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
int mm_printers(MMPrinter *out,int capacity){
 cups_dest_t *dests=NULL;http_t *http=httpConnect2(cupsServer(),ippPort(),NULL,AF_UNSPEC,HTTP_ENCRYPTION_IF_REQUESTED,1,3000,NULL);if(!http)return -1;httpSetTimeout(http,3,NULL,NULL);int n=cupsGetDests2(http,&dests);ipp_status_t status=cupsLastError();httpClose(http);if(n<0 || (n==0 && status>=IPP_STATUS_ERROR_BAD_REQUEST))return -1;int count=n<capacity?n:capacity;
 for(int i=0;i<count;i++){memset(&out[i],0,sizeof(out[i]));snprintf(out[i].name,sizeof(out[i].name),"%s",dests[i].name?dests[i].name:"");const char *info=cupsGetOption("printer-info",dests[i].num_options,dests[i].options);snprintf(out[i].info,sizeof(out[i].info),"%s",info?info:"");const char *state=cupsGetOption("printer-state",dests[i].num_options,dests[i].options);out[i].state=state?atoi(state):0;out[i].is_default=dests[i].is_default;}
 cupsFreeDests(n,dests);return count;
}
#pragma clang diagnostic pop
