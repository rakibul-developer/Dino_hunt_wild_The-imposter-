package dino;

import android.app.*;
import android.view.*;
import android.hardware.Camera;
import android.os.SystemClock;
import android.widget.*;

@SuppressWarnings("deprecation")
public final class InviteScanner {
    private static volatile String value="";
    public static String result() { return value; }

    public static void open(Activity a) {
        value="";
        a.runOnUiThread(()->{
            if(a.isFinishing()) { value="cancel"; return; }
            Dialog dialog=new Dialog(a,android.R.style.Theme_Black_NoTitleBar_Fullscreen);
            FrameLayout root=new FrameLayout(a);
            SurfaceView view=new SurfaceView(a);
            root.addView(view);
            Button back=new Button(a);
            back.setText("Cancel   /   Keep the full code straight and centered");
            back.setOnClickListener(v->dialog.dismiss());
            root.addView(back,new FrameLayout.LayoutParams(-2,-2,Gravity.TOP|Gravity.CENTER_HORIZONTAL));
            dialog.setContentView(root);
            class Preview implements SurfaceHolder.Callback, Camera.PreviewCallback {
                Camera camera;
                int w,h;
                long next;
                public void surfaceCreated(SurfaceHolder holder) {
                    try {
                        camera=Camera.open();
                        Camera.Parameters p=camera.getParameters();
                        int cost=Integer.MAX_VALUE;
                        for(Camera.Size s:p.getSupportedPreviewSizes()) {
                            int n=Math.abs(s.width-960)+Math.abs(s.height-540);
                            if(n<cost) { w=s.width; h=s.height; cost=n; }
                        }
                        p.setPreviewSize(w,h);
                        if(p.getSupportedFocusModes().contains("continuous-picture"))
                            p.setFocusMode("continuous-picture");
                        camera.setParameters(p);
                        camera.setPreviewDisplay(holder);
                        camera.setPreviewCallback(this);
                        camera.startPreview();
                    } catch(Exception e) { value="unavailable"; dialog.dismiss(); }
                }
                public void surfaceChanged(SurfaceHolder h,int f,int w,int ht) {}
                public void surfaceDestroyed(SurfaceHolder holder) { release(); }
                void release() {
                    if(camera!=null) {
                        camera.setPreviewCallback(null);
                        camera.release();
                        camera=null;
                    }
                }
                public void onPreviewFrame(byte[] data,Camera c) {
                    if(camera==null||data==null||data.length<w*h||SystemClock.elapsedRealtime()<next)return;
                    next=SystemClock.elapsedRealtime()+125;
                    String code=Reader.read(data,w,h);
                    if(code!=null) { value=code; dialog.dismiss(); }
                }
            }
            Preview p=new Preview();
            view.getHolder().addCallback(p);
            dialog.setOnDismissListener(d->{p.release();if(value.isEmpty())value="cancel";});
            dialog.show();
        });
    }
}
