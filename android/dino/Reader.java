package dino;

import java.util.ArrayList;

/** Reads the game's fixed QR layout from a luminance plane. */
final class Reader {
    static class Spot {
        double x, y, s;
        int hits=1;
        Spot(double X,double Y,double S) { x=X; y=Y; s=S; }
    }

    static boolean pattern(int a,int b,int c,int d,int e) {
        double m=(a+b+c+d+e)/7.;
        return m>=2 && Math.abs(c-3*m)<m && Math.abs(a-m)<.7*m
            && Math.abs(b-m)<.7*m && Math.abs(d-m)<.7*m && Math.abs(e-m)<.7*m;
    }

    static String read(byte[] img,int w,int h) {
        int lo=255,hi=0;
        for(int i=0;i<w*h;i+=19) {
            int b=img[i]&255;
            lo=Math.min(lo,b);
            hi=Math.max(hi,b);
        }
        if(hi-lo<48)return null;
        int t=(hi+lo)/2;
        ArrayList<Spot> list=new ArrayList<>();
        for(int y=1;y<h;y+=2) {
            int a=0,b=0,c=0,d=0,e=0;
            boolean black=false;
            for(int x=0;x<w;x++) {
                boolean v=(img[y*w+x]&255)<t;
                if(v==black) { e++; continue; }
                if(black && pattern(a,b,c,d,e)) {
                    int cx=x-e-d-c/2;
                    int top=y,bot=y;
                    while(top>0 && (img[(top-1)*w+cx]&255)<t)top--;
                    while(bot<h-1 && (img[(bot+1)*w+cx]&255)<t)bot++;
                    int u=top-1,l=bot+1;
                    while(u>=0 && (img[u*w+cx]&255)>=t)u--;
                    while(l<h && (img[l*w+cx]&255)>=t)l++;
                    int f=u,g=l;
                    while(f>=0 && (img[f*w+cx]&255)<t)f--;
                    while(g<h && (img[g*w+cx]&255)<t)g++;
                    if(pattern(u-f,top-u-1,bot-top+1,l-bot-1,g-l)) {
                        double cy=(top+bot)*.5,s=(a+b+c+d+e)/7.;
                        boolean merged=false;
                        for(Spot p:list)if(Math.abs(p.x-cx)<s && Math.abs(p.y-cy)<s) {
                            p.x=(p.x*p.hits+cx)/(p.hits+1);
                            p.y=(p.y*p.hits+cy)/(p.hits+1);
                            p.hits++;
                            merged=true;
                            break;
                        }
                        if(!merged && list.size()<45)list.add(new Spot(cx,cy,s));
                    }
                }
                a=b; b=c; c=d; d=e; e=1; black=v;
            }
        }
        for(Spot o:list)for(Spot r:list)for(Spot b:list) {
            if(o==r||o==b||b==r||o.hits<2||r.hits<2||b.hits<2)continue;
            double ux=(r.x-o.x)/14,uy=(r.y-o.y)/14,vx=(b.x-o.x)/14,vy=(b.y-o.y)/14;
            if(ux*vy-uy*vx<=0 || Math.abs(ux*vx+uy*vy)>.21*o.s*o.s
                || Math.abs(Math.hypot(ux,uy)-o.s)>.38*o.s
                || Math.abs(Math.hypot(vx,vy)-o.s)>.38*o.s)continue;
            boolean[] diff=new boolean[441];
            int errs=0;
            for(int k=0;k<441;k++) {
                int i=k%21-3,j=k/21-3,x=(int)Math.round(o.x+i*ux+j*vx),y=(int)Math.round(o.y+i*uy+j*vy);
                if(x<0||x>=w||y<0||y>=h) { errs=441; break; }
                diff[k]=((img[y*w+x]&255)<t)!=(Grid.BASE.charAt(k)=='1');
            }
            if(errs>0)continue;
            StringBuilder result=new StringBuilder();
            for(int i=0;i<12;i++) {
                int n=0;
                for(int j=0;j<4;j++) {
                    int ix=i*4+j;
                    if(diff[Grid.POS[ix]]) {
                        n+=1<<j;
                        for(int z:Grid.DIFF[ix])diff[z]=!diff[z];
                    }
                }
                if(n>9) { errs=441; break; }
                result.append(n);
            }
            for(boolean bit:diff)if(bit)errs++;
            if(errs<=12)return result.toString();
        }
        return null;
    }
}
