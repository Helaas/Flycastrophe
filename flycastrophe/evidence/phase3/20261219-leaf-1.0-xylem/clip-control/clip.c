#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl32.h>
#include <stdio.h>
#include <string.h>
typedef void (*CC)(GLenum, GLenum);
static GLuint sh(GLenum t,const char*s){GLuint o=glCreateShader(t);glShaderSource(o,1,&s,0);glCompileShader(o);GLint k;glGetShaderiv(o,GL_COMPILE_STATUS,&k);if(!k){char b[500];glGetShaderInfoLog(o,500,0,b);puts(b);}return o;}
static void errs(const char*w){GLenum e;int n=0;printf("%s:",w);while((e=glGetError())!=GL_NO_ERROR&&n++<5)printf(" 0x%x",e);puts(n?"":" no error");}
/* window depth of a triangle at clip z=0.5,w=1: 0.75 with -1..1, 0.5 with 0..1; found with GL_LESS against a cleared depth */
static float depth(void){float lo=0,hi=1;for(int i=0;i<16;i++){float m=(lo+hi)/2;glClearDepthf(m);glClearColor(0,0,0,0);glDepthMask(1);glDepthFunc(GL_ALWAYS);glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);glDepthFunc(GL_LESS);glDrawArrays(GL_TRIANGLES,0,3);unsigned char p[4];glReadPixels(4,4,1,1,GL_RGBA,GL_UNSIGNED_BYTE,p);if(p[0]>128)hi=m;else lo=m;}return (lo+hi)/2;}
int main(void){
 PFNEGLGETPLATFORMDISPLAYEXTPROC gpd=(void*)eglGetProcAddress("eglGetPlatformDisplayEXT");
 EGLDisplay d=eglGetDisplay(EGL_DEFAULT_DISPLAY);EGLint a,b;
 if(!eglInitialize(d,&a,&b)){printf("default display failed 0x%x\n",eglGetError()); if(gpd){d=gpd(0x31DD,0,0);if(!eglInitialize(d,&a,&b)){printf("surfaceless failed 0x%x\n",eglGetError());return 1;}}}
 eglBindAPI(EGL_OPENGL_ES_API);
 EGLint ca[]={EGL_RENDERABLE_TYPE,EGL_OPENGL_ES3_BIT,EGL_NONE};EGLConfig c;EGLint n=0;eglChooseConfig(d,ca,&c,1,&n);
 int vers[][2]={{3,0},{3,2}};
 for(int v=0;v<2;v++){EGLint xa[]={EGL_CONTEXT_MAJOR_VERSION,vers[v][0],EGL_CONTEXT_MINOR_VERSION,vers[v][1],EGL_NONE};
 EGLContext x=eglCreateContext(d,c,0,xa);if(!eglMakeCurrent(d,0,0,x)){printf("makecurrent 0x%x\n",eglGetError());continue;}
 printf("== asked %d.%d: %s\n",vers[v][0],vers[v][1],glGetString(GL_VERSION));
 const char*e=(const char*)glGetString(GL_EXTENSIONS);printf("lists GL_EXT_clip_control: %s\n",e&&strstr(e,"GL_EXT_clip_control")?"yes":"no");
 CC cc=(CC)eglGetProcAddress("glClipControlEXT");printf("proc %p\n",(void*)cc);if(!cc)continue;
 errs("before");GLint m=-1;glGetIntegerv(0x935D,&m);printf("mode before 0x%x\n",m);errs("get");
 cc(0x8CA1,0x935F);errs("set zero-to-one");m=-1;glGetIntegerv(0x935D,&m);printf("mode after 0x%x\n",m);errs("get");
 GLuint f,rb[2];glGenFramebuffers(1,&f);glBindFramebuffer(GL_FRAMEBUFFER,f);glGenRenderbuffers(2,rb);glBindRenderbuffer(GL_RENDERBUFFER,rb[0]);glRenderbufferStorage(GL_RENDERBUFFER,GL_RGBA8,16,16);glFramebufferRenderbuffer(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_RENDERBUFFER,rb[0]);
 glBindRenderbuffer(GL_RENDERBUFFER,rb[1]);glRenderbufferStorage(GL_RENDERBUFFER,GL_DEPTH32F_STENCIL8,16,16);glFramebufferRenderbuffer(GL_FRAMEBUFFER,GL_DEPTH_STENCIL_ATTACHMENT,GL_RENDERBUFFER,rb[1]);
 printf("fbo 0x%x\n",glCheckFramebufferStatus(GL_FRAMEBUFFER));glViewport(0,0,16,16);glEnable(GL_DEPTH_TEST);
 GLuint p=glCreateProgram();glAttachShader(p,sh(GL_VERTEX_SHADER,"#version 300 es\nvoid main(){vec2 q[3]=vec2[3](vec2(-1.,-1.),vec2(3.,-1.),vec2(-1.,3.));gl_Position=vec4(q[gl_VertexID],.5,1.);}"));glAttachShader(p,sh(GL_FRAGMENT_SHADER,"#version 300 es\nprecision mediump float;out vec4 o;void main(){o=vec4(1.);}"));glLinkProgram(p);glUseProgram(p);
 GLuint va;glGenVertexArrays(1,&va);glBindVertexArray(va);
 printf("window depth of clip z 0.5 after zero-to-one: %.4f (0.5 = honoured, 0.75 = ignored)\n",depth());errs("draw");
 cc(0x8CA1,0x935E);printf("after negative-one-to-one: %.4f\n",depth());errs("draw");
 eglMakeCurrent(d,0,0,0);}
 return 0;}
