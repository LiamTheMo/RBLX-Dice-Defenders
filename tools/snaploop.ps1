param([string]$Dir,[string]$Names,[int]$Sec=90,[int]$MX=18,[int]$MY=324)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing @"
using System;using System.Runtime.InteropServices;
public class W{
 [DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint f);
 [DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int c);
 [DllImport("user32.dll")]public static extern bool IsIconic(IntPtr h);
 [StructLayout(LayoutKind.Sequential)]public struct RECT{public int L,T,R,B;}
}
"@
$n=$Names.Split(','); $p=Get-Process RobloxStudioBeta|?{$_.MainWindowHandle -ne 0}|select -First 1; $h=$p.MainWindowHandle
New-Item -ItemType Directory -Force $Dir|Out-Null
$done=@{}; $end=(Get-Date).AddSeconds($Sec); $k=0
while((Get-Date) -lt $end -and $done.Count -lt $n.Count){
 if([W]::IsIconic($h)){[W]::ShowWindow($h,9)|Out-Null}; if($k%3 -eq 0){[W]::SetForegroundWindow($h)|Out-Null}; $k++
 $r=New-Object W+RECT;[W]::GetWindowRect($h,[ref]$r)|Out-Null
 $bmp=New-Object System.Drawing.Bitmap ($r.R-$r.L),($r.B-$r.T)
 $g=[System.Drawing.Graphics]::FromImage($bmp);$dc=$g.GetHdc();[W]::PrintWindow($h,$dc,2)|Out-Null;$g.ReleaseHdc($dc);$g.Dispose()
 if($bmp.Height -lt 400){$bmp.Dispose();Start-Sleep -Milliseconds 200;continue}
 $c=$bmp.GetPixel($MX,$MY)
 if($c.R -gt 200 -and $c.G -lt 60){
  $i=[int][math]::Round($c.B/10)
  if($i -ge 1 -and $i -le $n.Count -and -not $done[$i]){
   $rect=New-Object System.Drawing.Rectangle 24,330,1697,703
   $bmp.Clone($rect,$bmp.PixelFormat).Save("$Dir\$($n[$i-1]).png",[System.Drawing.Imaging.ImageFormat]::Png); $done[$i]=1}
 }
 $lastc=$c;$maxR=[math]::Max($maxR,$c.R);$bmp.Dispose()
}
"saved $($done.Count) of $($n.Count) frames=$k maxR=$maxR last=$lastc size=$($r.R-$r.L)x$($r.B-$r.T)"
