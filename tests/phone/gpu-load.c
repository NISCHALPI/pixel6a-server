// A heavy, repeatable drawing job for the graphics chip: gpu-load SECONDS
// Prints pictures per second and a checksum, which must be the same at every speed.
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl3.h>
#include <fcntl.h>
#include <gbm.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define N 1024
static void need(int ok, const char *w) { if (!ok) { fprintf(stderr, "FAIL %s (EGL %#x GL %#x)\n", w, eglGetError(), glGetError()); exit(1); } }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec * 1e-9; }
static GLuint shader(GLenum k, const char *s) { GLuint h = glCreateShader(k); GLint ok; glShaderSource(h, 1, &s, 0); glCompileShader(h); glGetShaderiv(h, GL_COMPILE_STATUS, &ok); need(ok, "shader"); return h; }
int main(int n, char **a) {
	double secs = n > 1 ? atof(a[1]) : 5;
	int fd = open("/dev/dri/renderD128", O_RDWR | O_CLOEXEC); need(fd >= 0, "open");
	struct gbm_device *g = gbm_create_device(fd); need(!!g, "gbm");
	EGLDisplay d = eglGetPlatformDisplay(EGL_PLATFORM_GBM_KHR, g, 0); need(eglInitialize(d, 0, 0), "egl"); eglBindAPI(EGL_OPENGL_ES_API);
	EGLint ca[] = { EGL_SURFACE_TYPE, 0, EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_NONE }, xa[] = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE }, k; EGLConfig c;
	need(eglChooseConfig(d, ca, &c, 1, &k) && k, "config"); EGLContext x = eglCreateContext(d, c, 0, xa); need(x && eglMakeCurrent(d, 0, 0, x), "context");
	need(!!strstr((const char *)glGetString(GL_RENDERER), "Mali-G78"), "the graphics chip");
	GLuint p = glCreateProgram();
	glAttachShader(p, shader(GL_VERTEX_SHADER, "#version 300 es\nvoid main(){vec2 q=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(q*2.-1.,0.,1.);}"));
	// whole-number and decimal work on every pixel, fed by the last picture through a texture
	glAttachShader(p, shader(GL_FRAGMENT_SHADER, "#version 300 es\nprecision highp float;precision highp int;precision highp usampler2D;uniform usampler2D t;uniform uint f;out uvec4 o;"
		"void main(){uvec2 q=uvec2(gl_FragCoord.xy);uint h=q.x*1664525u+q.y*1013904223u+f*69069u;vec2 z=vec2(q)/512.-vec2(1.4,1.);vec2 c=z;uint m=0u;"
		"for(int i=0;i<96;i++){z=vec2(z.x*z.x-z.y*z.y,2.*z.x*z.y)+c;if(dot(z,z)>4.){m=uint(i);break;}h^=h<<13;h^=h>>17;h^=h<<5;h+=uint(i);}"
		"uvec4 b=texelFetch(t,ivec2(h&1023u,(h>>10)&1023u),0);o=uvec4(h&255u,(h>>8)&255u,m,255u)^(b&uvec4(127u));}"));
	glLinkProgram(p); GLint ok; glGetProgramiv(p, GL_LINK_STATUS, &ok); need(ok, "link"); glUseProgram(p);
	GLuint t[2], fb[2]; glGenTextures(2, t); glGenFramebuffers(2, fb); GLuint z[4] = { 0 };
	for (int i = 0; i < 2; i++) { glBindTexture(GL_TEXTURE_2D, t[i]); glTexStorage2D(GL_TEXTURE_2D, 1, GL_RGBA8UI, N, N); glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST); glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
		glBindFramebuffer(GL_FRAMEBUFFER, fb[i]); glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, t[i], 0); need(glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE, "framebuffer"); }
	glViewport(0, 0, N, N); GLint uf = glGetUniformLocation(p, "f"); static uint32_t px[N * N];
	uint64_t first = 0; int rounds = 0; double start = now();
	do {   // the same 24 pictures each round, so every round must end the same
		for (int i = 0; i < 2; i++) { glBindFramebuffer(GL_FRAMEBUFFER, fb[i]); glClearBufferuiv(GL_COLOR, 0, z); }
		for (unsigned f = 0; f < 24; f++) { glBindFramebuffer(GL_FRAMEBUFFER, fb[f & 1]); glBindTexture(GL_TEXTURE_2D, t[~f & 1]); glUniform1ui(uf, f); glDrawArrays(GL_TRIANGLES, 0, 3); }
		{ static uint32_t w[N * N * 4]; glReadPixels(0, 0, N, N, GL_RGBA_INTEGER, GL_UNSIGNED_INT, w); need(glGetError() == GL_NO_ERROR, "read"); for (int i = 0; i < N * N; i++) px[i] = w[i * 4] | w[i * 4 + 1] << 8 | w[i * 4 + 2] << 16 | w[i * 4 + 3] << 24; }
		uint64_t h = 1469598103934665603ull; for (int i = 0; i < N * N; i++) h = (h ^ px[i]) * 1099511628211ull;
		if (!rounds) first = h; else if (h != first) { printf("WRONG round %d\n", rounds); return 1; }
		rounds++;
	} while (now() - start < secs);
	printf("%.1f pictures/s, %d rounds, checksum %016llx\n", rounds * 24 / (now() - start), rounds, (unsigned long long)first);
	return 0;
}
