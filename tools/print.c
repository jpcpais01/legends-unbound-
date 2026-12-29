// Independent depth pass for the courier on mobile GLES. Inputs are the
// unmodified INK3 mesh surfaces and the current pose, never sprite frames.
// Output retains the exact R (ramp), G (depth), B (part/relief) contract
// used by miniature.gdshaderinc, including the witness and mirror passes.
#include "gdextension_interface.h"

typedef struct { float x,y,z; } V;
typedef struct { float x,y,z,w; } Row;
typedef struct { float x,y; } Pair;
typedef struct {
    float x,y,depth,height;
    V normal;
    float burnish,station,material,layer;
} Vertex;
typedef struct {
    float width,height,ox,oy,scale,c,s,lens,h,heat,shine,deck,cast,dx,dy,style;
    V pin;
    Row bones[69];
} Pose;
typedef struct {
    const Pose *pose;
    int width,height;
    uint32_t *pixels;
    float *depth;
    const uint8_t *palette;
    float eye_y,eye_z;
} Stage;
typedef struct { const uint8_t *bytes; int64_t size; } Span;

static GDExtensionInterfaceMemAlloc allocate;
static GDExtensionInterfaceMemFree release;
static float low(float a,float b){return a<b?a:b;}
static float high(float a,float b){return a>b?a:b;}
static float clamp(float x,float a,float b){return low(b,high(a,x));}
static float smooth(float a,float b,float x){
    float f=clamp((x-a)/(b-a),0,1);
    return f*f*(3-2*f);
}
static V unit(V v){
    float n=1/__builtin_sqrtf(high(1e-14f,v.x*v.x+v.y*v.y+v.z*v.z));
    return (V){v.x*n,v.y*n,v.z*n};
}
static float dot(Row r,V p){return p.x*r.x+p.y*r.y+p.z*r.z;}
static float absf(float f){return __builtin_fabsf(f);}
static int cut(float x){return x>=.29f?1:x<=-.29f?-1:0;}

// Keep these lights in sync with enamel.gdshaderinc.
static uint32_t enamel(const Stage *s,const Vertex *v,V n,float station,float burn,float depth){
    const Pose *p=s->pose;
    n=unit(n);
    float incidence=s->eye_y*n.y+s->eye_z*n.z;
    if(incidence<0){ n=(V){-n.x,-n.y,-n.z}; incidence=-incidence; }
    int mat=(int)clamp(v->material+.5f,0,31),layer=(int)clamp(v->layer+.5f,0,15);
    int steel=layer>=1 && layer<=3;
    int metal=mat==3 || mat==4 || mat==6 || mat==9 || (mat>=12 && mat<24) || mat==28;
    float sky=high(0,(-.6f*n.x+.24f*n.y+.89f*n.z)*.9092f);
    float rim=high(0,(-.81f*n.x-.44f*n.y+.27f*n.z)*1.0411f);
    float bounce=high(0,.69f*n.x+.65f*n.y-.3f*n.z);
    float band=(-.31f*n.x+.68f*n.y+.72f*n.z)*.9636f;
    float edge=1-incidence;
    float value=.151f+.296f*sky+.08f*bounce+.047f*n.z+burn;
    value+=rim*rim*(.29f+.035f*metal);
    if(metal) value+=.018f+smooth(.924f,.995f,band)*.238f+
        .129f*(1-smooth(.005f,.056f,absf(band-.77f)))+.074f*edge*edge;
    if(steel) value-=.54f*high(0,value-burn-.545f);
    else value-=.31f*high(0,value-.723f);
    if(mat==10 || mat==31)value+=.074f;
    if(steel){
        float gleam=clamp(1-absf(station*.0119f-p->shine)*7,0,1);
        value+=.033f+.15f*p->heat+.122f*gleam*gleam;
    }
    if(layer==2){
        float x=absf(station)*.0123f,tilt=.243f*n.x-.108f*n.y+.095f*n.z;
        float stripe=absf(x+tilt-.689f);
        value+=.142f*(1-smooth(.012f,.123f,stripe))+.077f*(1-smooth(.012f,.048f,absf(x+tilt-.37f)))
              -.109f*(1-smooth(.012f,.153f,absf(stripe-.177f)))+.075f*smooth(.839f,1,x);
        if(mat==15 || mat==18 || mat==23)value+=.075f+.158f*p->heat;
    }
    int ink=64+8*(mat>=24?mat-12:mat)+(int)clamp(8*value,0,7);
    int z=(int)clamp(depth*.70f+143.5f,64,255);
    int part=68+10*layer+cut(n.x)+3*cut((p->lens*n.y-p->h*n.z)*.825f);
    return 0xff000000u|(part<<16)|(z<<8)|ink;
}

static void project(const Pose *p,Vertex *v,V q){
    float side=p->c*q.x-p->s*q.y,far=p->s*q.x+p->c*q.y;
    v->height=q.z;
    v->depth=far*p->h+q.z*p->lens;
    v->x=p->ox+p->scale*(side+(p->cast?p->dx*q.z:0));
    v->y=p->oy+p->scale*(p->cast?.695f*far+p->dy*q.z:p->lens*far-p->h*q.z);
}

static void triangle(Stage *s,const Vertex *a,const Vertex *b,const Vertex *c,int silk){
    float dx=b->x-a->x,dy=b->y-a->y,ex=c->x-a->x,ey=c->y-a->y;
    float det=dx*ey-dy*ex;
    if(absf(det)<1e-7f)return;
    int x0=(int)clamp(low(a->x,low(b->x,c->x))+.4999f,0,s->width);
    int y0=(int)clamp(low(a->y,low(b->y,c->y))+.4999f,0,s->height);
    int x1=(int)clamp(high(a->x,high(b->x,c->x))+.5001f,0,s->width);
    int y1=(int)clamp(high(a->y,high(b->y,c->y))+.5001f,0,s->height);
    if(x1<=x0 || y1<=y0)return;
    float inv=1/det;
    for(int y=y0;y<y1;y++)for(int x=x0;x<x1;x++){
        float fx=x+.5f-a->x,fy=y+.5f-a->y;
        float u=(fx*ey-fy*ex)*inv,v=(fy*dx-fx*dy)*inv,w=1-u-v;
        if(low(w,low(u,v))<-.00001f)continue;
        int i=x+y*s->width;
        #define AT(f) (a->f*w+b->f*u+c->f*v)
        if(s->pose->deck && AT(height)<-.04f)continue;
        if(s->pose->cast){s->pixels[i]=0xffffffffu;continue;}
        float depth=AT(depth);
        if(depth<s->depth[i])continue;
        uint32_t color;
        if(silk){
            int tx=(int)clamp(AT(station),0,151);
            int ty=(int)clamp(AT(material),0,31)+32*(int)clamp(s->pose->style,0,5);
            if(!s->palette[(tx+256*(ty+7))*4+3])continue;
            int sheen=(int)clamp((AT(burnish)-.54f)*32+.5f,0,31);
            color=0xff000000u|((224+sheen)<<16)|((64+ty)<<8)|(64+tx);
        }else{
            V n={AT(normal.x),AT(normal.y),AT(normal.z)};
            color=enamel(s,a,n,AT(station),AT(burnish),depth);
        }
        #undef AT
        s->pixels[i]=color;
        s->depth[i]=depth;
    }
}

// One transformed vertex per distinct input. The index stream may
// reuse it on either face. A sword viewed edge-on stays correctly thin.
static void surface(Stage *s,Span raw){
    if(raw.size<8)return;
    const uint32_t *words=(const uint32_t*)raw.bytes;
    uint32_t n=words[0],count=words[1];
    if(!n || n>65536 || count%3 || count>400000 || raw.size!=8+40*n+4*count)return;
    const V *vertices=(const V*)(words+2),*normals=vertices+n;
    const Pair *uv=(const Pair*)(normals+n),*uv2=uv+n;
    const uint32_t *ids=(const uint32_t*)(uv2+n);
    Vertex *points=allocate(sizeof(Vertex)*n);
    if(!points)return;
    const Pose *p=s->pose;
    for(uint32_t i=0;i<n;i++){
        const Row *r=p->bones+3*(int)clamp(uv[i].x+.5f,0,22);
        V q=vertices[i],norm=normals[i];
        Vertex *v=points+i;
        project(p,v,(V){dot(r[0],q)+r[0].w,dot(r[1],q)+r[1].w,dot(r[2],q)+r[2].w});
        float nx=dot(r[0],norm),ny=dot(r[1],norm);
        v->normal=(V){p->c*nx-p->s*ny,p->s*nx+p->c*ny,dot(r[2],norm)};
        v->material=uv[i].y; v->station=q.x;
        v->burnish=uv2[i].x; v->layer=uv2[i].y;
    }
    for(uint32_t i=0;i<count;i+=3){
        uint32_t j=ids[i],k=ids[i+1],l=ids[i+2];
        if(j<n && k<n && l<n)triangle(s,points+j,points+k,points+l,0);
    }
    release(points);
}


// The same 25 ribs and rolled hem as taffeta.gd.
static void fabric(Stage *s,const Row *r){
    const float profile[]={0,.085f,.276f,.511f,.826f,.963f,1,1,.963f,.826f,.511f,.276f,.085f,0};
    const float ridge[]={.18f,.63f,1.12f,.19f,.95f,.54f,.12f,-.12f,-.31f,-.23f,-1.05f,-.13f,-.31f,-.18f};
    Vertex strip[2][14];
    for(int i=0;i<25;i++){
        const Row *edge=r+2*i,*fore=r+(i==24?48:2*i+2),*back=r+(i?2*i-2:0);
        #define TANGENT(k) (fore[0].k+fore[1].k-back[0].k-back[1].k)
        V u={TANGENT(x),TANGENT(y),TANGENT(z)};
        V v={edge[1].x-edge[0].x,edge[1].y-edge[0].y,edge[1].z-edge[0].z};
        V n=unit((V){u.y*v.z-u.z*v.y,u.z*v.x-u.x*v.z,u.x*v.y-u.y*v.x});
        Vertex *row=strip[i%2],*prev=strip[1-i%2];
        float f=i/24.f;
        for(int j=0;j<14;j++){
            float b=profile[j],lift=ridge[j]*(1-.52f*smooth(.72f,1,f));
            #define CLOTH(k) (s->pose->pin.k+edge->k+b*v.k+lift*n.k)
            // The cloth solver integrates wind in world coordinates.
            // Applying the torso heading here would rotate it twice.
            V q={CLOTH(x),CLOTH(y),CLOTH(z)};
            const Pose *p=s->pose;
            row[j].x=p->ox+p->scale*q.x;
            row[j].y=p->oy+p->scale*(p->lens*q.y-p->h*q.z);
            row[j].depth=p->h*q.y+p->lens*q.z;
            row[j].height=q.z;
            row[j].station=f*152;row[j].material=b*32;
            row[j].burnish=edge->w+b*(edge[1].w-edge->w)+.052f*lift;
        }
        if(i)for(int j=0;j<14;j++){
            int k=(j+1)%14;
            triangle(s,prev+j,prev+k,row+j,1);
            triangle(s,row+j,prev+k,row+k,1);
        }
    }
}

// Resolve the courier's paint before uploading it. The first plane remains
// untouched for sword depth tests and reflections. A second, independently
// bound RGBA plane is directly drawable even without any canvas material.
static int part(uint32_t p){return (p>>16)&255;}
static float seam(uint32_t center,uint32_t other){
    if(!other || part(other)>=224)return 0;
    float dz=(int)((other>>8)&255)-(int)((center>>8)&255);
    if(dz<1)return 0;
    int piece=(part(center)-64)/10!=(part(other)-64)/10;
    float rim=(center&248)!=(other&248)?.49f*smooth(.33f,3.8f,dz):0;
    return high(rim,smooth(1.42f,5.91f,dz)*(piece?1:.54f));
}
static uint32_t channel(float v){return (uint32_t)clamp(v+.5f,0,255);}
static uint32_t rgba(float r,float g,float b){
    return 0xff000000u|channel(r)|(channel(g)<<8)|(channel(b)<<16);
}
static int resolve(const Stage *s,uint32_t *target){
    int w=s->width,h=s->height,covered=0;
    const uint32_t *src=s->pixels;
    int style=(int)clamp(s->pose->style,0,5);
    for(int y=0;y<h;y++){
        // Extra transparent columns keep this sheet distinct from the
        // encoded material pages recognised by swatches.gdshader.
        uint32_t *row=target+y*(w+4);
        for(int x=w;x<w+4;x++)row[x]=0;
        for(int x=0;x<w;x++){
            int i=y*w+x;
            uint32_t c=src[i],l=x?src[i-1]:0,r=x+1<w?src[i+1]:0,
                     u=y?src[i-w]:0,d=y+1<h?src[i+w]:0;
            if(!c){
                row[x]=(l|r|u|d)?0xff110406u:0;
                continue;
            }
            int code=part(c);
            if(code>=224){
                int tx=(int)(c&255)-64,ty=(int)((c>>8)&255)-57;
                if(tx<0 || tx>151 || ty<7 || ty>=199){row[x]=0;continue;}
                const uint8_t *p=s->palette+4*(ty*256+tx);
                float light=.54f+(code-224)/32.f;
                row[x]=rgba(p[0]*light,p[1]*light,p[2]*(.57f+.464f*light));
                continue;
            }
            int k=(int)(c&255)-64;
            if(k>=96 && code>=104)k+=96;
            if(k<0 || k>255){row[x]=0;continue;}
            if(code>=104)covered++;
            const uint8_t *p=s->palette+4*(style*256+k);
            float f=.85f*high(high(seam(c,l),seam(c,r)),high(seam(c,u),seam(c,d)));
            float red=p[0]+(8-p[0])*f,green=p[1]+(5-p[1])*f,blue=p[2]+(21-p[2])*f;
            int slope=(code-64)%10;
            float nx=slope%3-1,ny=slope/3-1;
            if(nx*ny!=0){nx*=.7071f;ny*=.7071f;}
            float light=high(red,high(green,blue))/255;
            if(w==460){
                float key=high(0,.67f*nx-.74f*ny),fire=high(0,-.82f*nx+.57f*ny);
                float gain=smooth(.09f,.22f,light)*(1-smooth(.63f,.97f,light))*(code<104?230:166);
                row[x]=rgba(red+gain*(.042f*key*key+.21f*fire*fire),
                            green+gain*(.146f*key*key+.094f*fire*fire),
                            blue+gain*(.204f*key*key+.019f*fire*fire));
            }else{
                float plane=high(0,-.61f*nx-.79f*ny);
                float glint=smooth(.079f,.21f,light)*(1-smooth(.59f,.91f,light));
                float sky=(.167f+.236f*light)*smooth(.074f,.236f,light)*(1-.88f*smooth(.72f,1.1f,light));
                float key=sky*plane*(code<104?377:224);
                float rim=glint*69*(.29f+plane*plane);
                row[x]=rgba(red+.104f*key+.13f*rim,green+.163f*key+.21f*rim,blue+.27f*key+.23f*rim);
            }
        }
    }
    return covered;
}

// One static method. No game state, resource paths or object pointers
// survive a call. Packed arrays remain owned by the Godot caller.
enum { CONFIG, BLADE, BODY, CREST, THREAD, INKS, ARGS };
#define BYTES GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY
static GDExtensionInterfaceGetProcAddress api;
static GDExtensionClassLibraryPtr library;
static GDExtensionInterfacePackedByteArrayOperatorIndexConst read_bytes;
static GDExtensionInterfacePackedByteArrayOperatorIndex write_bytes;
static GDExtensionInterfaceVariantGetType variant_type;
static GDExtensionTypeFromVariantConstructorFunc convert;
static GDExtensionVariantFromTypeConstructorFunc wrap;
static GDExtensionPtrDestructor drop;
static GDExtensionPtrConstructor make;
static GDExtensionPtrBuiltInMethod resize_array,array_size;
static GDExtensionInterfaceStringNameNewWithLatin1Chars name_new;
static GDExtensionPtrDestructor name_drop;
static uint64_t type_name;

static void draw(const void *const *args,void *output){
    Span spans[ARGS];
    for(int i=0;i<ARGS;i++){
        int64_t n=0;
        array_size((void*)args[i],NULL,&n,0);
        spans[i]=(Span){n?read_bytes(args[i],0):NULL,n};
    }
    if(spans[0].size!=sizeof(Pose))return;
    const Pose *p=(const Pose*)spans[0].bytes;
    if(!(p->width>=1 && p->width<=1024 && p->height>=1 && p->height<=1024))return;
    Stage s={.pose=p,.width=(int)p->width,.height=(int)p->height};
    int count=s.width*s.height;
    int color=!p->cast && spans[INKS].size>=199*256*4;
    int64_t bytes=4*count+(color?4*(s.width+4)*s.height:0),status=0;
    const void *sizes[]={&bytes};
    resize_array(output,sizes,&status,1);
    if(status)return;
    s.pixels=(uint32_t*)write_bytes(output,0);
    if(!s.pixels)return;
    for(int i=0;i<count;i++)s.pixels[i]=0;
    if(!p->cast){
        s.depth=allocate(count*sizeof(float));
        if(!s.depth){bytes=0;resize_array(output,sizes,&status,1);return;}
        for(int i=0;i<count;i++)s.depth[i]=-10000;
    }
    V eye=unit((V){0,p->h,p->lens});
    s.eye_y=eye.y;s.eye_z=eye.z;
    for(int i=BLADE;i<=CREST;i++)surface(&s,spans[i]);
    if(spans[THREAD].size==50*sizeof(Row) && spans[INKS].size>=199*256*4 && !p->cast){
        s.palette=spans[INKS].bytes;
        fabric(&s,(const Row *)spans[THREAD].bytes);
    }
    if(s.depth)release(s.depth);
    if(color){
        s.palette=spans[INKS].bytes;
        int body=resolve(&s,s.pixels+count);
        if(spans[BODY].size && body<128){
            // Report missing geometry instead of a valid-looking empty image.
            bytes=0;
            resize_array(output,sizes,&status,1);
        }
    }
}

static void call(void *data,void *instance,const void *const *in,int64_t count,void *out,GDExtensionCallError *error){
    (void)data;(void)instance;
    error->error=GDEXTENSION_CALL_OK;
    uint64_t packed[ARGS][2],result[2];
    const void *args[ARGS];
    make(result,NULL);
    int valid=0;
    if(count==ARGS){
        for(;valid<ARGS;valid++){
            if(variant_type(in[valid])!=BYTES)break;
            convert(packed[valid],(void*)in[valid]);
            args[valid]=packed[valid];
        }
    }
    if(valid==ARGS)draw(args,result);
    else error->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
    wrap(out,result);
    drop(result);
    for(int i=0;i<valid;i++)drop(packed[i]);
}
static void ptrcall(void *data,void *instance,const void *const *args,void *out){
    (void)data;(void)instance;
    draw(args,out);
}
#define FN(T,k) ((GDExtensionInterface##T)(void *)api(k))
static void unmount(void *data,GDExtensionInitializationLevel level){
    (void)data;
    if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
    FN(ClassdbUnregisterExtensionClass,"classdb_unregister_extension_class")(library,&type_name);
    name_drop(&type_name);
}
static GDExtensionPtrBuiltInMethod method(const char *key,int64_t id){
    uint64_t name;
    name_new(&name,key,0);
    GDExtensionPtrBuiltInMethod f=FN(VariantGetPtrBuiltinMethod,"variant_get_ptr_builtin_method")(BYTES,&name,id);
    name_drop(&name);
    return f;
}
static void mount(void *data,GDExtensionInitializationLevel level){
    (void)data;
    if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
    allocate=FN(MemAlloc,"mem_alloc");release=FN(MemFree,"mem_free");
    variant_type=FN(VariantGetType,"variant_get_type");
    name_new=FN(StringNameNewWithLatin1Chars,"string_name_new_with_latin1_chars");
    name_drop=FN(VariantGetPtrDestructor,"variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    make=FN(VariantGetPtrConstructor,"variant_get_ptr_constructor")(BYTES,0);
    drop=FN(VariantGetPtrDestructor,"variant_get_ptr_destructor")(BYTES);
    wrap=FN(GetVariantFromTypeConstructor,"get_variant_from_type_constructor")(BYTES);
    convert=FN(GetVariantToTypeConstructor,"get_variant_to_type_constructor")(BYTES);
    read_bytes=FN(PackedByteArrayOperatorIndexConst,"packed_byte_array_operator_index_const");
    write_bytes=FN(PackedByteArrayOperatorIndex,"packed_byte_array_operator_index");
    resize_array=method("resize",848867239);
    array_size=method("size",3173160232);
    name_new(&type_name,"CourierRaster",0);
    uint64_t parent,paint,empty=0,hint=0,names[ARGS];
    name_new(&parent,"Object",0);
    name_new(&paint,"paint",0);
    GDExtensionClassCreationInfo6 cls={.is_abstract=1,.is_exposed=1};
    FN(ClassdbRegisterExtensionClass6,"classdb_register_extension_class6")(library,&type_name,&parent,&cls);
    const char *labels[ARGS]={"pose","sword","body","crest","hem","inks"};
    GDExtensionPropertyInfo result={.type=BYTES,.name=&empty,.class_name=&empty,.hint_string=&hint,.usage=6};
    GDExtensionPropertyInfo args[ARGS];
    GDExtensionClassMethodArgumentMetadata meta[ARGS]={0};
    for(int i=0;i<ARGS;i++){
        name_new(&names[i],labels[i],0);
        args[i]=result;args[i].name=&names[i];
    }
    GDExtensionClassMethodInfo info={
        .name=&paint,.call_func=call,.ptrcall_func=ptrcall,
        .method_flags=GDEXTENSION_METHOD_FLAG_NORMAL|GDEXTENSION_METHOD_FLAG_STATIC,
        .has_return_value=1,.return_value_info=&result,.argument_count=ARGS,
        .arguments_info=args,.arguments_metadata=meta
    };
    FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(library,&type_name,&info);
    for(int i=0;i<ARGS;i++)name_drop(&names[i]);
    name_drop(&parent);name_drop(&paint);
}
__attribute__((visibility("default")))
GDExtensionBool starfall_init(GDExtensionInterfaceGetProcAddress get,GDExtensionClassLibraryPtr lib,
                              GDExtensionInitialization *init){
    api=get;library=lib;
    init->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;
    init->userdata=NULL;
    init->initialize=mount;init->deinitialize=unmount;
    return 1;
}
