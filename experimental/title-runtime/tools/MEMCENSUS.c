#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <psapi.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#pragma comment(lib, "psapi.lib")

#define MAX_REGIONS 262144
#define CLASSES 10
#define TOP 12
typedef struct { uintptr_t allocation, base; uint64_t bytes; DWORD state, type, protect; } Region;
typedef struct { uintptr_t base; uint64_t committed, whole; int category; } Large;
static const char *class_name[CLASSES] = {
 "guest_private_under_1tib", "guest_mapped_small", "guest_mapped_1gib_plus",
 "host_heap_segment_0xfd0000", "host_allocation_4mib", "host_writecombine",
 "host_private_large", "host_private_small", "host_mapped", "image"
};
static int compare_region(const void *a, const void *b) {
 const Region *x=(const Region *)a, *y=(const Region *)b;
 if(x->allocation<y->allocation)return -1;
 if(x->allocation>y->allocation)return 1;
 if(x->base<y->base)return -1;
 return x->base>y->base;
}
static int classify(const Region *r, uint64_t whole) {
 if(r->type==MEM_IMAGE)return 9;
 if(r->type==MEM_MAPPED)return r->allocation >= ((uintptr_t)1<<40) ? 8 : (whole >= (1ULL<<30) ? 2:1);
 if(r->allocation < ((uintptr_t)1<<40))return 0;
 if(whole==0xfd0000ULL)return 3;
 if(whole==(4ULL<<20))return 4;
 if(r->protect & PAGE_WRITECOMBINE)return 5;
 return whole>=(1ULL<<20) ? 6:7;
}
static void insert_top(Large *top, Large a) {
 for(int i=0;i<TOP;i++) {
  if(a.committed>top[i].committed) {
   for(int j=TOP-1;j>i;j--)top[j]=top[j-1];
   top[i]=a;return;
  }
 }
}
int main(int argc,char **argv) {
 if(argc!=2){fprintf(stderr,"usage MEMCENSUS.EXE <pid>\n");return 64;}
 char *end=NULL;
 unsigned long n=strtoul(argv[1],&end,10);
 if(!argv[1][0] || !end || *end || !n){fprintf(stderr,"BAD_PID\n");return 64;}
 DWORD pid=(DWORD)n;
 HANDLE h=OpenProcess(PROCESS_QUERY_INFORMATION|PROCESS_VM_READ,FALSE,pid);
 if(!h){fprintf(stderr,"OPEN_PROCESS_FAILED %lu\n",(unsigned long)GetLastError());return 65;}
 char image[4096]={0};DWORD len=(DWORD)sizeof(image)-1;
 if(!QueryFullProcessImageNameA(h,0,image,&len)){fprintf(stderr,"IMAGE_FAILED\n");CloseHandle(h);return 66;}
 PROCESS_MEMORY_COUNTERS_EX pmc={0};
 pmc.cb=(DWORD)sizeof(pmc);
 if(!GetProcessMemoryInfo(h,(PROCESS_MEMORY_COUNTERS *)&pmc,pmc.cb)){fprintf(stderr,"COUNTERS_FAILED\n");CloseHandle(h);return 67;}
 FILETIME created,exited,kernel,user;
 if(!GetProcessTimes(h,&created,&exited,&kernel,&user)){fprintf(stderr,"TIMES_FAILED\n");CloseHandle(h);return 68;}
 SYSTEM_INFO si; GetNativeSystemInfo(&si);
 uintptr_t max=(uintptr_t)si.lpMaximumApplicationAddress,at=0;
 size_t cap=8192,count=0;
 Region *r=(Region *)malloc(cap*sizeof(*r));
 if(!r){CloseHandle(h);return 70;}
 unsigned long long query_count=0;int failed=0;
 while(at<=max) {
  MEMORY_BASIC_INFORMATION mbi={0};
  SIZE_T got=VirtualQueryEx(h,(LPCVOID)at,&mbi,sizeof(mbi));
  if(!got) {
   DWORD e=GetLastError();
   if(e!=ERROR_INVALID_PARAMETER || at+0x10000<max) {
    fprintf(stderr,"VIRTUAL_QUERY_FAILED at=%llx error=%lu\n",(unsigned long long)at,(unsigned long)e);failed=1;
   }
   break;
  }
  if(!mbi.RegionSize){fprintf(stderr,"ZERO_SIZE_REGION\n");failed=1;break;}
  if(mbi.State!=MEM_FREE) {
   if(count>=MAX_REGIONS){fprintf(stderr,"TOO_MANY_REGIONS\n");failed=1;break;}
   if(count==cap){
    size_t more=cap*2;
    Region *next=(Region *)realloc(r,more*sizeof(*r));
    if(!next){fprintf(stderr,"REALLOC_FAILED\n");failed=1;break;}
    r=next;cap=more;
   }
   r[count++]=(Region){(uintptr_t)mbi.AllocationBase,(uintptr_t)mbi.BaseAddress,(uint64_t)mbi.RegionSize,mbi.State,mbi.Type,mbi.Protect};
  }
  query_count++;
  uintptr_t base=(uintptr_t)mbi.BaseAddress;
  if(mbi.RegionSize>(SIZE_T)(UINTPTR_MAX-base))break;
  uintptr_t next=base+(uintptr_t)mbi.RegionSize;
  if(next<=at){fprintf(stderr,"REGION_LOOP\n");failed=1;break;}
  at=next;
 }
 if(failed){free(r);CloseHandle(h);return 71;}
 qsort(r,count,sizeof(*r),compare_region);
 uint64_t committed[CLASSES]={0},reserved[CLASSES]={0},allocations[CLASSES]={0},sum=0;
 uint64_t wc_bins[6]={0},wc_bin_counts[6]={0};
 Large wc_top[TOP]={0};
 Large top[TOP]={0};
 for(size_t i=0;i<count;) {
  size_t j=i;uint64_t whole=0,group=0,wc_group=0;int leading=7;unsigned mask=0;
  while(j<count && r[j].allocation==r[i].allocation) {
   if(UINT64_MAX-whole<r[j].bytes){fprintf(stderr,"SIZE_OVERFLOW\n");free(r);CloseHandle(h);return 72;}
   whole+=r[j].bytes;j++;
  }
  for(size_t k=i;k<j;k++) {
   int c=classify(&r[k],whole);
   if(r[k].state==MEM_COMMIT) {
    committed[c]+=r[k].bytes;sum+=r[k].bytes;
    if(c==5)wc_group+=r[k].bytes;
    if(!group)leading=c;
    group+=r[k].bytes;
    if(!(mask&(1U<<c)))allocations[c]++;
    mask|=(1U<<c);
   }else if(r[k].state==MEM_RESERVE)reserved[c]+=r[k].bytes;
  }
  insert_top(top,(Large){r[i].allocation,group,whole,leading});
  if(wc_group){
   int bin=wc_group<(1ULL<<20)?0:wc_group<(4ULL<<20)?1:wc_group<(16ULL<<20)?2:wc_group<(64ULL<<20)?3:wc_group<(256ULL<<20)?4:5;
   wc_bins[bin]+=wc_group;wc_bin_counts[bin]++;
   insert_top(wc_top,(Large){r[i].allocation,wc_group,whole,5});
  }
  i=j;
 }
 printf("MEMCENSUS_V1 pid=%lu create_filetime=%08lx:%08lx image=%s\n",
  (unsigned long)pid,(unsigned long)created.dwHighDateTime,(unsigned long)created.dwLowDateTime,image);
 printf("PRIVATE_USAGE_BYTES=%llu WORKING_SET_BYTES=%llu QUERY_COMMITTED_BYTES=%llu REGION_COUNT=%llu QUERY_STEPS=%llu\n",
  (unsigned long long)pmc.PrivateUsage,(unsigned long long)pmc.WorkingSetSize,
  (unsigned long long)sum,(unsigned long long)count,query_count);
 for(int k=0;k<CLASSES;k++)printf("CLASS=%s committed_bytes=%llu reserved_bytes=%llu allocations=%llu\n",
  class_name[k],(unsigned long long)committed[k],(unsigned long long)reserved[k],(unsigned long long)allocations[k]);
 for(int k=0;k<TOP && top[k].committed;k++)printf("TOP=%d base=%llx committed_bytes=%llu allocation_size_bytes=%llu class=%s\n",
  k+1,(unsigned long long)top[k].base,(unsigned long long)top[k].committed,
  (unsigned long long)top[k].whole,class_name[top[k].category]);
 uint64_t wc_sum=0,wc_count=0;
 for(int i=0;i<6;i++){wc_sum+=wc_bins[i];wc_count+=wc_bin_counts[i];}
 if(wc_sum!=committed[5] || wc_count!=allocations[5]){
  fprintf(stderr,"WC_ACCOUNTING_MISMATCH\n");free(r);CloseHandle(h);return 73;
 }
 static const char *bins[6]={"lt_1mib","1_to_4mib","4_to_16mib","16_to_64mib","64_to_256mib","ge_256mib"};
 for(int i=0;i<6;i++)printf("WC_BIN=%s bytes=%llu allocations=%llu\n",bins[i],(unsigned long long)wc_bins[i],(unsigned long long)wc_bin_counts[i]);
 for(int i=0;i<TOP&&wc_top[i].committed;i++)printf("WC_TOP=%d base=%llx committed_bytes=%llu allocation_size_bytes=%llu\n",i+1,(unsigned long long)wc_top[i].base,(unsigned long long)wc_top[i].committed,(unsigned long long)wc_top[i].whole);
 puts("WC_ACCOUNTING_COMPLETE");
 puts("MEMCENSUS_COMPLETE");
 free(r);CloseHandle(h);return 0;
}
