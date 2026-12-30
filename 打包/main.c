/* Local offline launcher for the bundled Apple Silicon runtime. */
#include <mach-o/dyld.h>
#include <limits.h>
#include <stdio.h>
#include <unistd.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
int main(int argc, char **argv) {
    char exe[PATH_MAX], path[PATH_MAX], engine[PATH_MAX], pack[PATH_MAX];
    uint32_t size=sizeof(exe);
    if (_NSGetExecutablePath(exe, &size) || !realpath(exe, path)) return 111;
    char *end=strrchr(path,'/');
    if (!end) return 111;
    *end='\0';
    if (snprintf(engine,sizeof(engine),"%s/GameRuntime",path)>=(int)sizeof(engine)
        || snprintf(pack,sizeof(pack),"%s/../Resources/Linchuan.zip",path)>=(int)sizeof(pack)) return 112;
    char **args=calloc((size_t)argc+4, sizeof(*args));
    if (!args) return 113;
    args[0]=engine;
    args[1]="--main-pack";
    args[2]=pack;
    int dest=3;
    for(int i=1;i<argc;i++) {
        if (strncmp(argv[i],"-psn_",5)==0) continue;
        args[dest++]=argv[i];
    }
    args[dest]=NULL;
    if (chdir(path)) return 114;
    execv(engine,args);
    fprintf(stderr,"Unable to launch the game runtime: %s\n",strerror(errno));
    free(args);
    return 115;
}
