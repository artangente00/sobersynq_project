using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class BeaconBgCleaner
{
    public static void Clean(string inputPath, string outputPath)
    {
        using (var src = new Bitmap(inputPath))
        using (var bmp = new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb))
        {
            using (var g = Graphics.FromImage(bmp))
            {
                g.DrawImage(src, 0, 0, src.Width, src.Height);
            }

            int w = bmp.Width;
            int h = bmp.Height;
            var rect = new Rectangle(0, 0, w, h);
            var data = bmp.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int stride = data.Stride;
            int bytes = stride * h;
            byte[] px = new byte[bytes];
            Marshal.Copy(data.Scan0, px, 0, bytes);

            Func<int,int,bool> isBgCandidate = (x,y) =>
            {
                int i = y * stride + x * 4;
                byte b = px[i + 0];
                byte g = px[i + 1];
                byte r = px[i + 2];
                int max = Math.Max(r, Math.Max(g, b));
                int min = Math.Min(r, Math.Min(g, b));
                int sat = max - min;
                int lum = (r + g + b) / 3;
                return lum > 145 && sat < 26;
            };

            bool[] seen = new bool[w * h];
            var q = new Queue<int>();
            Action<int,int> enqueue = (x,y) =>
            {
                if (x < 0 || y < 0 || x >= w || y >= h) return;
                int id = y * w + x;
                if (seen[id]) return;
                if (!isBgCandidate(x,y)) return;
                seen[id] = true;
                q.Enqueue(id);
            };

            for (int x = 0; x < w; x++) { enqueue(x,0); enqueue(x,h-1); }
            for (int y = 0; y < h; y++) { enqueue(0,y); enqueue(w-1,y); }

            while (q.Count > 0)
            {
                int id = q.Dequeue();
                int x = id % w;
                int y = id / w;
                enqueue(x+1,y); enqueue(x-1,y); enqueue(x,y+1); enqueue(x,y-1);
            }

            for (int y = 0; y < h; y++)
            {
                for (int x = 0; x < w; x++)
                {
                    int id = y * w + x;
                    if (!seen[id]) continue;
                    int i = y * stride + x * 4;
                    px[i + 3] = 0;
                }
            }

            Marshal.Copy(px, 0, data.Scan0, bytes);
            bmp.UnlockBits(data);
            bmp.Save(outputPath, ImageFormat.Png);
        }
    }
}
