# Folder Sizes installer: builds a disk space analyzer (summary, list, circle, blocks, duplicates) and adds "Show folder sizes" to the right-click menu.
# Current user only, no admin needed.
$ErrorActionPreference = 'Stop'
try {
$dir = "$env:LOCALAPPDATA\FolderSizes"
$exe = "$dir\FolderSizes.exe"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Remove-Item "$dir\FolderSizes.ps1" -ErrorAction SilentlyContinue

$source = @'
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

// ===================== Data =====================

static class Cats
{
    public const int Count = 8, Other = 7;
    public static readonly string[] Names = { "Video", "Pictures", "Music & audio", "Archives & disk images",
        "Programs & system", "Documents & text", "Game & 3D data", "Other" };
    public static readonly Color[] Colors = {
        Color.FromArgb(228, 87, 46), Color.FromArgb(46, 134, 222), Color.FromArgb(142, 68, 173), Color.FromArgb(243, 156, 18),
        Color.FromArgb(96, 125, 139), Color.FromArgb(106, 176, 76), Color.FromArgb(0, 168, 181), Color.FromArgb(180, 180, 180) };
    static readonly Dictionary<string, byte> map = new Dictionary<string, byte>(StringComparer.OrdinalIgnoreCase);

    static Cats()
    {
        string[] lists = {
            "mp4 mkv avi mov wmv webm m4v flv mpg mpeg ts m2ts mts vob 3gp",
            "jpg jpeg png gif bmp tif tiff webp heic heif raw cr2 cr3 nef arw dng psd psb svg ico exr hdr tga kra xcf",
            "mp3 wav flac aac ogg m4a wma aif aiff opus mid midi als alp wem bnk fsb",
            "zip rar 7z pack tar gz tgz bz2 xz zst iso img cab vhd vhdx vmdk wim esd",
            "exe dll sys msi msp msix appx drv ocx cpl mui so lib pdb node cat",
            "pdf doc docx xls xlsx ppt pptx odt ods odp txt md rtf csv epub json xml html htm css js ts cs py c cpp h hpp java log ini cfg yml yaml",
            "pak uasset umap ubulk bundle assets ress resource unity3d fbx blend obj glb gltf vpk bsa ba2 forge big wad pck rpf asset prefab mat anim",
        };
        for (int i = 0; i < lists.Length; i++)
            foreach (var e in lists[i].Split(' ')) map["." + e] = (byte)i;
    }

    public static byte Of(string name)
    {
        byte c;
        return map.TryGetValue(Path.GetExtension(name), out c) ? c : (byte)Other;
    }
}

class FileEntry
{
    public string Name;
    public long Size, Time;
    public byte Cat;
    public bool Removed;
    public DirNode Dir;
    public string FullPath { get { return Path.Combine(Dir.FullPath, Name); } }
}

class DirNode
{
    public string Name, FullPath;
    public DirNode Parent;
    public long Size, Files, Folders, OldSize, Newest;
    public long[] CatSize = new long[Cats.Count], CatFiles = new long[Cats.Count];
    public bool Denied, Removed;
    public List<DirNode> Kids = new List<DirNode>();
    public List<FileEntry> FileList = new List<FileEntry>();

    public int MainCat()
    {
        int best = Cats.Other; long max = 0;
        for (int i = 0; i < Cats.Count; i++) if (CatSize[i] > max) { max = CatSize[i]; best = i; }
        return best;
    }

    public void Count(FileEntry f, int sign)
    {
        Size += sign * f.Size; Files += sign;
        CatSize[f.Cat] += sign * f.Size; CatFiles[f.Cat] += sign;
        if (f.Time < Scanner.OldCutoff) OldSize += sign * f.Size;
        if (sign > 0 && f.Time > Newest) Newest = f.Time;
    }

    public void Absorb(DirNode k, int sign)
    {
        Size += sign * k.Size; Files += sign * k.Files; Folders += sign * (k.Folders + 1); OldSize += sign * k.OldSize;
        for (int i = 0; i < Cats.Count; i++) { CatSize[i] += sign * k.CatSize[i]; CatFiles[i] += sign * k.CatFiles[i]; }
        if (sign > 0) { if (k.Denied) Denied = true; if (k.Newest > Newest) Newest = k.Newest; }
    }
}

// Shared helpers for "an item" = a DirNode or a FileEntry.
static class Item
{
    public static long Size(object o) { var d = o as DirNode; return d != null ? d.Size : ((FileEntry)o).Size; }
    public static string Name(object o) { var d = o as DirNode; return d != null ? d.Name : ((FileEntry)o).Name; }
    public static long Time(object o) { var d = o as DirNode; return d != null ? d.Newest : ((FileEntry)o).Time; }
    public static string PathOf(object o) { var d = o as DirNode; return d != null ? d.FullPath : ((FileEntry)o).FullPath; }
    public static DirNode DirOf(object o) { return o as DirNode ?? ((FileEntry)o).Dir; }

    // Folders and files of n merged into one list, biggest first, without empty items.
    public static List<object> Children(DirNode n)
    {
        var r = new List<object>(n.Kids.Count + n.FileList.Count);
        int i = 0, j = 0;
        while (i < n.Kids.Count || j < n.FileList.Count)
        {
            if (j >= n.FileList.Count || (i < n.Kids.Count && n.Kids[i].Size >= n.FileList[j].Size)) r.Add(n.Kids[i++]);
            else r.Add(n.FileList[j++]);
        }
        int k = r.Count;
        while (k > 0 && Size(r[k - 1]) <= 0) k--;
        r.RemoveRange(k, r.Count - k);
        return r;
    }

    public static bool IsUnder(DirNode x, DirNode d) { for (; x != null; x = x.Parent) if (x == d) return true; return false; }

    public static string Rel(DirNode root, DirNode d)
    {
        if (d == root) return "(this folder)";
        return d.FullPath.Substring(root.FullPath.Length).TrimStart('\\');
    }
}

static class Scanner
{
    public static int Folders;
    public static long OldCutoff = DateTime.UtcNow.AddYears(-1).Ticks;
    // Cloud-only placeholders (OneDrive "files on demand") take no disk space.
    const FileAttributes CloudOnly = FileAttributes.Offline | (FileAttributes)0x40000 | (FileAttributes)0x400000;

    public static int BySize(DirNode a, DirNode b) { return b.Size.CompareTo(a.Size); }
    static int FileBySize(FileEntry a, FileEntry b) { return b.Size.CompareTo(a.Size); }

    public static DirNode ScanRoot(string path)
    {
        OldCutoff = DateTime.UtcNow.AddYears(-1).Ticks;
        Folders = 0;
        var root = new DirNode { Name = path, FullPath = path };
        var subdirs = new List<string>();
        ReadDir(root, subdirs);
        var kids = new DirNode[subdirs.Count];
        Parallel.For(0, subdirs.Count, new ParallelOptions { MaxDegreeOfParallelism = 4 },
            i => { kids[i] = Scan(subdirs[i], root); });
        foreach (var k in kids) { root.Kids.Add(k); root.Absorb(k, 1); }
        Finish(root);
        return root;
    }

    static DirNode Scan(string path, DirNode parent)
    {
        var n = new DirNode { Name = Path.GetFileName(path), FullPath = path, Parent = parent };
        Interlocked.Increment(ref Folders);
        var subdirs = new List<string>();
        ReadDir(n, subdirs);
        foreach (var s in subdirs) { var k = Scan(s, n); n.Kids.Add(k); n.Absorb(k, 1); }
        Finish(n);
        return n;
    }

    static void ReadDir(DirNode n, List<string> subdirs)
    {
        try
        {
            foreach (var fi in new DirectoryInfo(n.FullPath).EnumerateFileSystemInfos())
            {
                var attr = fi.Attributes;
                if ((attr & FileAttributes.Directory) != 0)
                {
                    if ((attr & FileAttributes.ReparsePoint) == 0) subdirs.Add(fi.FullName); // skip junctions and links
                    continue;
                }
                if ((attr & CloudOnly) != 0) continue;
                var f = new FileEntry { Name = fi.Name, Size = ((FileInfo)fi).Length, Time = fi.LastWriteTimeUtc.Ticks, Dir = n, Cat = Cats.Of(fi.Name) };
                n.FileList.Add(f);
                n.Count(f, 1);
            }
        }
        catch { n.Denied = true; }
    }

    static void Finish(DirNode n)
    {
        n.Kids.Sort(BySize); n.FileList.Sort(FileBySize);
        n.Kids.TrimExcess(); n.FileList.TrimExcess();
    }
}

static class Model
{
    public static void RemoveFile(FileEntry f)
    {
        f.Removed = true;
        f.Dir.FileList.Remove(f);
        for (var n = f.Dir; n != null; n = n.Parent) n.Count(f, -1);
        Resort(f.Dir);
    }

    public static void RemoveDir(DirNode d)
    {
        d.Removed = true;
        d.Parent.Kids.Remove(d);
        for (var n = d.Parent; n != null; n = n.Parent) n.Absorb(d, -1);
        Resort(d.Parent);
    }

    static void Resort(DirNode n) { for (; n.Parent != null; n = n.Parent) n.Parent.Kids.Sort(Scanner.BySize); }

    public static bool Gone(object o)
    {
        var f = o as FileEntry;
        if (f != null && f.Removed) return true;
        for (var d = Item.DirOf(o); d != null; d = d.Parent) if (d.Removed) return true;
        return false;
    }

    // Moves to the Recycle Bin, then updates the tree. True only if it is really gone from disk.
    public static bool Recycle(object it)
    {
        string p = Item.PathOf(it);
        var d = it as DirNode;
        try
        {
            if (d != null)
                Microsoft.VisualBasic.FileIO.FileSystem.DeleteDirectory(p, Microsoft.VisualBasic.FileIO.UIOption.OnlyErrorDialogs,
                    Microsoft.VisualBasic.FileIO.RecycleOption.SendToRecycleBin);
            else
                Microsoft.VisualBasic.FileIO.FileSystem.DeleteFile(p, Microsoft.VisualBasic.FileIO.UIOption.OnlyErrorDialogs,
                    Microsoft.VisualBasic.FileIO.RecycleOption.SendToRecycleBin);
        }
        catch { }
        if (d != null ? Directory.Exists(p) : File.Exists(p)) return false;
        if (d != null) RemoveDir(d); else RemoveFile((FileEntry)it);
        return true;
    }

    // The k biggest files under root (of one category if cat >= 0). Lists are sorted, so most of the tree is skipped.
    public static List<FileEntry> TopFiles(DirNode root, int cat, int k)
    {
        var top = new List<FileEntry>();
        TopWalk(root, cat, k, top);
        return top;
    }

    static void TopWalk(DirNode n, int cat, int k, List<FileEntry> top)
    {
        foreach (var f in n.FileList)
        {
            if (top.Count == k && f.Size <= top[k - 1].Size) break;
            if (cat >= 0 && f.Cat != cat) continue;
            int lo = 0, hi = top.Count;
            while (lo < hi) { int mid = (lo + hi) / 2; if (top[mid].Size >= f.Size) lo = mid + 1; else hi = mid; }
            top.Insert(lo, f);
            if (top.Count > k) top.RemoveAt(k);
        }
        foreach (var d in n.Kids)
        {
            if (top.Count == k && d.Size <= top[k - 1].Size) break;
            if (cat >= 0 && (d.CatSize[cat] == 0 || (top.Count == k && d.CatSize[cat] <= top[k - 1].Size))) continue;
            TopWalk(d, cat, k, top);
        }
    }
}

// ===================== Cleanup hints =====================

class Hint { public object Item; public string Why; }

static class Hints
{
    public const long MinSize = 20L << 20;
    static readonly Dictionary<string, string> dirs = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);

    static Hints()
    {
        const string cache = "App cache. Rebuilt automatically, the app may start a bit slower once.";
        dirs["node_modules"] = "Node.js packages. 'npm install' brings them back.";
        dirs["temp"] = dirs["tmp"] = "Temporary files. Usually safe to delete.";
        dirs["$recycle.bin"] = "Recycle Bin. Empty it to get this space back.";
        dirs["__pycache__"] = "Python cache. Rebuilt automatically.";
        dirs[".gradle"] = "Gradle cache. Rebuilt on the next build.";
        foreach (var c in new[] { "cache", "code cache", "gpucache", "shadercache", "dxcache", "glcache", "nv_cache", "d3dscache", "cache_data" })
            dirs[c] = cache;
        dirs["crashdumps"] = dirs["minidump"] = "Crash dumps. Safe to delete.";
        dirs["windows.old"] = "Old Windows install. Remove it with Disk Cleanup > Clean up system files.";
        dirs["softwaredistribution"] = "Windows Update files. Disk Cleanup can remove the old ones.";
        dirs["deriveddatacache"] = "Unreal Engine cache. Rebuilt when the project opens.";
        dirs["npm-cache"] = "npm cache. 'npm cache clean --force' clears it.";
        dirs["downloads"] = "Downloads. Look for old installers, videos and archives.";
    }

    public static List<Hint> Find(DirNode root)
    {
        var list = new List<Hint>();
        Walk(root, list);
        list.Sort((a, b) => Item.Size(b.Item).CompareTo(Item.Size(a.Item)));
        return list;
    }

    static void Walk(DirNode n, List<Hint> list)
    {
        foreach (var f in n.FileList)
        {
            if (f.Size < MinSize) break;
            string why = FileWhy(f);
            if (why != null) list.Add(new Hint { Item = f, Why = why });
        }
        foreach (var k in n.Kids)
        {
            if (k.Size < MinSize) break;
            string why = DirWhy(k);
            if (why != null) list.Add(new Hint { Item = k, Why = why });
            else Walk(k, list);
        }
    }

    static string DirWhy(DirNode d)
    {
        string why;
        if (dirs.TryGetValue(d.Name, out why)) return why;
        if (d.Name.EndsWith("_BackUpThisFolder_ButDontShipItWithYourGame", StringComparison.OrdinalIgnoreCase))
            return "Unity IL2CPP build backup. Safe to delete.";
        var p = d.Parent;
        if (p != null && HasKid(p, "Assets") && HasKid(p, "ProjectSettings"))
        {
            if (Eq(d.Name, "Library")) return "Unity cache. Unity rebuilds it when the project opens.";
            if (Eq(d.Name, "obj") || Eq(d.Name, "Logs")) return "Unity build leftovers. Rebuilt automatically.";
        }
        return null;
    }

    static string FileWhy(FileEntry f)
    {
        if (Eq(f.Name, "hiberfil.sys")) return "Hibernation file. 'powercfg /h off' (as admin) removes it if you never hibernate.";
        string ext = Path.GetExtension(f.Name);
        if (Eq(ext, ".dmp")) return "Crash dump. Safe to delete.";
        if (Eq(ext, ".tmp")) return "Temporary file.";
        return null;
    }

    static bool Eq(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }
    static bool HasKid(DirNode p, string name) { foreach (var k in p.Kids) if (Eq(k.Name, name)) return true; return false; }
}

// ===================== Duplicates =====================

static class Dupes
{
    public static volatile bool Cancel;
    public static long Checked, Read;
    const int Part = 65536;

    [StructLayout(LayoutKind.Sequential)]
    struct FileInfoByHandle { public uint Attr, C1, C2, A1, A2, W1, W2, Serial, SizeHigh, SizeLow, Links, IndexHigh, IndexLow; }
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GetFileInformationByHandle(Microsoft.Win32.SafeHandles.SafeFileHandle h, out FileInfoByHandle info);

    public static long Wasted(List<FileEntry> g) { return (g.Count - 1) * g[0].Size; }

    // Same size -> same first+last 64 KB -> same full MD5. Hard links are skipped: deleting one frees nothing.
    public static List<List<FileEntry>> Find(DirNode root, long minSize)
    {
        Checked = 0; Read = 0;
        var bySize = new Dictionary<long, List<FileEntry>>();
        Collect(root, Math.Max(minSize, 1), bySize);
        var sizes = new List<long>(bySize.Keys);
        sizes.Sort();
        sizes.Reverse();
        var result = new List<List<FileEntry>>();
        foreach (var size in sizes)
        {
            if (Cancel) break;
            var g = bySize[size];
            if (g.Count < 2) continue;
            foreach (var a in SplitBy(g, PartHash))
            {
                if (a[0].Size <= 2 * Part) result.Add(a);
                else foreach (var b in SplitBy(a, FullHash)) result.Add(b);
            }
        }
        result.Sort((x, y) => Wasted(y).CompareTo(Wasted(x)));
        return result;
    }

    static void Collect(DirNode n, long min, Dictionary<long, List<FileEntry>> bySize)
    {
        foreach (var f in n.FileList)
        {
            if (f.Size < min) break;
            List<FileEntry> l;
            if (!bySize.TryGetValue(f.Size, out l)) bySize[f.Size] = l = new List<FileEntry>();
            l.Add(f);
        }
        foreach (var k in n.Kids) if (k.Size >= min) Collect(k, min, bySize);
    }

    static List<List<FileEntry>> SplitBy(List<FileEntry> g, Func<FileEntry, string> hash)
    {
        var d = new Dictionary<string, List<FileEntry>>();
        foreach (var f in g)
        {
            if (Cancel) break;
            string h = hash(f);
            if (h == null) continue;
            List<FileEntry> l;
            if (!d.TryGetValue(h, out l)) d[h] = l = new List<FileEntry>();
            l.Add(f);
        }
        var r = new List<List<FileEntry>>();
        foreach (var l in d.Values) if (l.Count > 1) r.Add(l);
        return r;
    }

    static FileStream Open(FileEntry f)
    {
        return new FileStream(f.FullPath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 16, FileOptions.SequentialScan);
    }

    static bool ReadFull(Stream s, byte[] buf, int off, int len)
    {
        while (len > 0) { int n = s.Read(buf, off, len); if (n <= 0) return false; off += n; len -= n; }
        return true;
    }

    static string PartHash(FileEntry f)
    {
        try
        {
            using (var s = Open(f))
            {
                FileInfoByHandle info;
                if (s.Length != f.Size) return null;
                if (GetFileInformationByHandle(s.SafeFileHandle, out info) && info.Links > 1) return null;
                int len = (int)Math.Min(f.Size, 2 * Part);
                var buf = new byte[len];
                if (f.Size <= 2 * Part) { if (!ReadFull(s, buf, 0, len)) return null; }
                else
                {
                    if (!ReadFull(s, buf, 0, Part)) return null;
                    s.Seek(-Part, SeekOrigin.End);
                    if (!ReadFull(s, buf, Part, Part)) return null;
                }
                Checked++; Read += len;
                using (var md5 = MD5.Create()) return Convert.ToBase64String(md5.ComputeHash(buf));
            }
        }
        catch { return null; }
    }

    static string FullHash(FileEntry f)
    {
        try
        {
            using (var s = Open(f))
            using (var md5 = MD5.Create())
            {
                var buf = new byte[1 << 20];
                int n;
                while ((n = s.Read(buf, 0, buf.Length)) > 0)
                {
                    if (Cancel) return null;
                    md5.TransformBlock(buf, 0, n, null, 0);
                    Read += n;
                }
                md5.TransformFinalBlock(buf, 0, 0);
                return Convert.ToBase64String(md5.Hash);
            }
        }
        catch { return null; }
    }
}

// ===================== Treemap layout =====================

static class Squarify
{
    // sizes: biggest first, all > 0. Returns one rectangle per size, together filling r.
    public static RectangleF[] Layout(long[] sizes, RectangleF r)
    {
        int n = sizes.Length;
        var res = new RectangleF[n];
        double total = 0;
        foreach (var s in sizes) total += s;
        int i = 0;
        while (i < n && r.Width > 0 && r.Height > 0 && total > 0)
        {
            double scale = r.Width * (double)r.Height / total;
            double side = Math.Min(r.Width, r.Height);
            int j = i;
            double rowSum = 0, worst = double.MaxValue;
            while (j < n)
            {
                double sum = rowSum + sizes[j];
                double w = Worst(sum, sizes[i], sizes[j], side, scale);
                if (j > i && w > worst) break;
                worst = w; rowSum = sum; j++;
            }
            double area = rowSum * scale;
            if (r.Width >= r.Height)
            {
                float colW = (float)(area / r.Height), y = r.Y;
                for (int k = i; k < j; k++) { float h = (float)(sizes[k] * scale / colW); res[k] = new RectangleF(r.X, y, colW, h); y += h; }
                r = new RectangleF(r.X + colW, r.Y, r.Width - colW, r.Height);
            }
            else
            {
                float rowH = (float)(area / r.Width), x = r.X;
                for (int k = i; k < j; k++) { float w = (float)(sizes[k] * scale / rowH); res[k] = new RectangleF(x, r.Y, w, rowH); x += w; }
                r = new RectangleF(r.X, r.Y + rowH, r.Width, r.Height - rowH);
            }
            total -= rowSum;
            i = j;
        }
        return res;
    }

    static double Worst(double sum, double max, double min, double side, double scale)
    {
        double a = sum * scale, s2 = side * side;
        return Math.Max(s2 * max * scale / (a * a), a * a / (s2 * min * scale));
    }
}

// ===================== UI helpers =====================

static class UI
{
    public static float Dpi = 1f, Zoom = 1f, Scale = 1f;
    public static Font Font, Bold, Small, Title, Big;
    public static bool Dark;
    public static Color Back, Panel, Ink, Muted, Line, Hover, Sel, Track, Frame;

    static UI() { SetZoom(1f); SetDark(false); }

    // Old fonts are left alone, not disposed: controls may still point at them until restyled.
    public static void SetZoom(float z)
    {
        Zoom = Math.Max(0.8f, Math.Min(2.5f, z));
        Scale = Dpi * Zoom;
        Font = new Font("Segoe UI", 9f * Zoom);
        Bold = new Font("Segoe UI Semibold", 9f * Zoom);
        Small = new Font("Segoe UI", 8f * Zoom);
        Title = new Font("Segoe UI Semibold", 14f * Zoom);
        Big = new Font("Segoe UI Semibold", 15f * Zoom);
    }

    public static void SetDark(bool dark)
    {
        Dark = dark;
        Back = dark ? Color.FromArgb(32, 32, 32) : Color.White;
        Panel = dark ? Color.FromArgb(43, 43, 43) : Color.FromArgb(243, 243, 243);
        Ink = dark ? Color.FromArgb(232, 232, 232) : Color.FromArgb(40, 40, 40);
        Muted = dark ? Color.FromArgb(160, 160, 160) : Color.FromArgb(105, 105, 105);
        Line = dark ? Color.FromArgb(70, 70, 70) : Color.FromArgb(222, 222, 222);
        Hover = dark ? Color.FromArgb(58, 58, 58) : Color.FromArgb(235, 235, 235);
        Sel = dark ? Color.FromArgb(38, 79, 120) : Color.FromArgb(204, 232, 255);
        Track = dark ? Color.FromArgb(62, 62, 62) : Color.FromArgb(232, 232, 232);
        Frame = dark ? Color.FromArgb(95, 95, 95) : Color.FromArgb(150, 150, 150);
    }

    // Size warning colours: under 100 MB none, then yellow, red, and bold deep red from 10 GB.
    public static Color SizeColor(long b)
    {
        if (b >= 10L << 30) return Dark ? Color.FromArgb(255, 70, 70) : Color.FromArgb(170, 0, 0);
        if (b >= 1L << 30) return Dark ? Color.FromArgb(255, 125, 95) : Color.FromArgb(215, 60, 30);
        if (b >= 100L << 20) return Dark ? Color.FromArgb(240, 200, 60) : Color.FromArgb(175, 125, 0);
        return Color.Empty;
    }
    public static bool SizeBold(long b) { return b >= 10L << 30; }

    public static void ColorSize(ListViewItem li, int col, long b)
    {
        var c = SizeColor(b);
        if (c.IsEmpty) return;
        li.UseItemStyleForSubItems = false;
        li.SubItems[col].ForeColor = c;
        if (SizeBold(b)) li.SubItems[col].Font = Bold;
    }

    public static bool WindowsIsDark()
    {
        try
        {
            using (var k = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"))
                return k != null && Equals(k.GetValue("AppsUseLightTheme"), 0);
        }
        catch { return false; }
    }

    public static int S(int px) { return (int)(px * Scale); }

    public static string Fmt(long b)
    {
        if (b >= 1L << 30) return (b / 1073741824.0).ToString("0.00") + " GB";
        if (b >= 1L << 20) return (b / 1048576.0).ToString("0.0") + " MB";
        if (b >= 1024) return (b / 1024.0).ToString("0") + " KB";
        return b + " B";
    }

    public static string Pct(long part, long whole) { return (whole > 0 ? part * 100.0 / whole : 0).ToString("0.0") + " %"; }
    public static string N(long n) { return n.ToString("N0"); }
    public static string Date(long ticks) { return ticks <= 0 ? "" : new DateTime(ticks, DateTimeKind.Utc).ToLocalTime().ToString("d"); }

    public static Color Mix(Color a, Color b, float t)
    {
        t = Math.Max(0f, Math.Min(1f, t));
        return Color.FromArgb((int)(a.R + (b.R - a.R) * t), (int)(a.G + (b.G - a.G) * t), (int)(a.B + (b.B - a.B) * t));
    }

    public static Color ColorOf(object o) { var d = o as DirNode; return Cats.Colors[d != null ? d.MainCat() : ((FileEntry)o).Cat]; }
    public static Color TextOn(Color c) { return c.R * 0.299 + c.G * 0.587 + c.B * 0.114 > 165 ? Color.FromArgb(30, 30, 30) : Color.White; }

    public static string CatText(object o)
    {
        var d = o as DirNode;
        return d != null ? "mostly " + Cats.Names[d.MainCat()].ToLowerInvariant() : Cats.Names[((FileEntry)o).Cat];
    }

    public static void Legend(Graphics g, DirNode root, int x, int y)
    {
        var order = new List<int>();
        for (int i = 0; i < Cats.Count; i++) if (root.CatSize[i] > 0) order.Add(i);
        order.Sort((a, b) => root.CatSize[b].CompareTo(root.CatSize[a]));
        int sq = S(10), lh = S(19);
        foreach (int c in order)
        {
            using (var b = new SolidBrush(Cats.Colors[c])) g.FillRectangle(b, x, y + (lh - sq) / 2, sq, sq);
            TextRenderer.DrawText(g, Cats.Names[c] + "  " + Pct(root.CatSize[c], root.Size), Small,
                new Rectangle(x + sq + S(6), y, S(220), lh), Muted, TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix);
            y += lh;
        }
    }
}

// Applies the current theme and zoom to standard controls.
static class Look
{
    [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)]
    static extern int SetWindowTheme(IntPtr h, string app, string id);
    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, IntPtr l);

    public static void Theme(IntPtr h, string name) { try { SetWindowTheme(h, name, null); } catch { } }

    public static void Strip(ToolStrip s) { s.Font = UI.Font; s.BackColor = UI.Panel; s.ForeColor = UI.Ink; }

    public static void List(ListView l, float ratio)
    {
        l.BackColor = UI.Back; l.ForeColor = UI.Ink; l.Font = UI.Font;
        if (ratio != 1f) foreach (ColumnHeader c in l.Columns) c.Width = (int)(c.Width * ratio);
        Theme(l.Handle, UI.Dark ? "DarkMode_ItemsView" : "Explorer");
        IntPtr header = SendMessage(l.Handle, 0x101F, IntPtr.Zero, IntPtr.Zero); // LVM_GETHEADER
        if (header != IntPtr.Zero) Theme(header, UI.Dark ? "DarkMode_ItemsView" : "ItemsView");
    }
}

// Makes a ListView's column header text follow the theme, via the header's custom-draw notifications.
class HeaderInk : NativeWindow
{
    [StructLayout(LayoutKind.Sequential)] struct NMHDR { public IntPtr hwndFrom; public IntPtr idFrom; public int code; }
    [StructLayout(LayoutKind.Sequential)] struct NMCUSTOMDRAW { public NMHDR hdr; public int stage; public IntPtr hdc; public int l, t, r, b; public IntPtr spec; public uint state; public IntPtr param; }
    [DllImport("gdi32.dll")] static extern int SetTextColor(IntPtr hdc, int color);

    public HeaderInk(ListView l)
    {
        if (l.IsHandleCreated) AssignHandle(l.Handle);
        l.HandleCreated += delegate { AssignHandle(l.Handle); };
        l.HandleDestroyed += delegate { ReleaseHandle(); };
    }

    protected override void WndProc(ref Message m)
    {
        if (m.Msg == 0x004E) // WM_NOTIFY from the header
        {
            var cd = (NMCUSTOMDRAW)Marshal.PtrToStructure(m.LParam, typeof(NMCUSTOMDRAW));
            if (cd.hdr.code == -12) // NM_CUSTOMDRAW
            {
                if (cd.stage == 1) { m.Result = (IntPtr)0x20; return; } // prepaint: ask for each item
                if (cd.stage == 0x10001) { SetTextColor(cd.hdc, ColorTranslator.ToWin32(UI.Ink)); m.Result = IntPtr.Zero; return; }
            }
        }
        base.WndProc(ref m);
    }
}

class ThemeColors : ProfessionalColorTable
{
    public override Color ToolStripGradientBegin { get { return UI.Panel; } }
    public override Color ToolStripGradientMiddle { get { return UI.Panel; } }
    public override Color ToolStripGradientEnd { get { return UI.Panel; } }
    public override Color ToolStripBorder { get { return UI.Panel; } }
    public override Color ToolStripDropDownBackground { get { return UI.Panel; } }
    public override Color ImageMarginGradientBegin { get { return UI.Panel; } }
    public override Color ImageMarginGradientMiddle { get { return UI.Panel; } }
    public override Color ImageMarginGradientEnd { get { return UI.Panel; } }
    public override Color MenuBorder { get { return UI.Line; } }
    public override Color MenuItemBorder { get { return UI.Sel; } }
    public override Color MenuItemSelected { get { return UI.Hover; } }
    public override Color MenuItemSelectedGradientBegin { get { return UI.Hover; } }
    public override Color MenuItemSelectedGradientEnd { get { return UI.Hover; } }
    public override Color MenuItemPressedGradientBegin { get { return UI.Panel; } }
    public override Color MenuItemPressedGradientMiddle { get { return UI.Panel; } }
    public override Color MenuItemPressedGradientEnd { get { return UI.Panel; } }
    public override Color ButtonSelectedHighlight { get { return UI.Hover; } }
    public override Color ButtonSelectedGradientBegin { get { return UI.Hover; } }
    public override Color ButtonSelectedGradientMiddle { get { return UI.Hover; } }
    public override Color ButtonSelectedGradientEnd { get { return UI.Hover; } }
    public override Color ButtonSelectedBorder { get { return UI.Line; } }
    public override Color ButtonPressedGradientBegin { get { return UI.Sel; } }
    public override Color ButtonPressedGradientMiddle { get { return UI.Sel; } }
    public override Color ButtonPressedGradientEnd { get { return UI.Sel; } }
    public override Color ButtonPressedBorder { get { return UI.Line; } }
    public override Color ButtonCheckedGradientBegin { get { return UI.Sel; } }
    public override Color ButtonCheckedGradientMiddle { get { return UI.Sel; } }
    public override Color ButtonCheckedGradientEnd { get { return UI.Sel; } }
    public override Color ButtonCheckedHighlight { get { return UI.Sel; } }
    public override Color ButtonCheckedHighlightBorder { get { return UI.Line; } }
    public override Color CheckBackground { get { return UI.Sel; } }
    public override Color CheckSelectedBackground { get { return UI.Sel; } }
    public override Color CheckPressedBackground { get { return UI.Sel; } }
    public override Color SeparatorDark { get { return UI.Line; } }
    public override Color SeparatorLight { get { return UI.Panel; } }
    public override Color StatusStripGradientBegin { get { return UI.Panel; } }
    public override Color StatusStripGradientEnd { get { return UI.Panel; } }
    public override Color OverflowButtonGradientBegin { get { return UI.Panel; } }
    public override Color OverflowButtonGradientMiddle { get { return UI.Panel; } }
    public override Color OverflowButtonGradientEnd { get { return UI.Panel; } }
    public override Color GripDark { get { return UI.Panel; } }
    public override Color GripLight { get { return UI.Panel; } }
}

class ThemeRenderer : ToolStripProfessionalRenderer
{
    public ThemeRenderer() : base(new ThemeColors()) { RoundedEdges = false; }

    protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e)
    {
        e.TextColor = !e.Item.Enabled || "muted".Equals(e.Item.Tag) ? UI.Muted : UI.Ink;
        base.OnRenderItemText(e);
    }

    protected override void OnRenderArrow(ToolStripArrowRenderEventArgs e) { e.ArrowColor = UI.Ink; base.OnRenderArrow(e); }
    protected override void OnRenderToolStripBorder(ToolStripRenderEventArgs e) { }
}

class Canvas : Control
{
    public Canvas() { DoubleBuffered = true; ResizeRedraw = true; }
}

// ===================== Circle (sunburst) =====================

class SunburstView : Control
{
    public event Action<object> Picked, Opened;
    public event Action GoUp;
    public event Action<object, Point> Menu;

    class Seg { public object Item; public int Depth, Count; public float Start, Sweep; public long Size; }
    const int MaxDepth = 4;
    DirNode root;
    List<Seg> segs = new List<Seg>();
    Seg hover;
    bool hoverCenter;

    public SunburstView() { DoubleBuffered = true; ResizeRedraw = true; }

    public void SetRoot(DirNode r)
    {
        root = r; segs.Clear(); hover = null;
        if (r != null && r.Size > 0) Add(r, 1, 0, 360);
        Invalidate();
    }

    void Add(DirNode n, int depth, float start, float sweep)
    {
        Seg small = null;
        float a = start;
        foreach (var it in Item.Children(n))
        {
            long size = Item.Size(it);
            float s = (float)(sweep * (double)size / n.Size);
            if (s < 1f)
            {
                // Children come biggest first, so everything from here on is tiny: one grey "smaller items" slice.
                if (small == null) { small = new Seg { Depth = depth, Start = a }; segs.Add(small); }
                small.Sweep += s; small.Size += size; small.Count++;
            }
            else
            {
                segs.Add(new Seg { Item = it, Depth = depth, Start = a, Sweep = s, Size = size, Count = 1 });
                var d = it as DirNode;
                if (d != null && depth < MaxDepth) Add(d, depth + 1, a, s);
            }
            a += s;
        }
    }

    void Geo(out float cx, out float cy, out float r0, out float ring)
    {
        float R = Math.Min(Width, Height) / 2f - UI.S(12);
        cx = Width / 2f; cy = Height / 2f;
        r0 = R * 0.3f; ring = (R - r0) / MaxDepth;
    }

    GraphicsPath SegPath(Seg s, float cx, float cy, float r0, float ring)
    {
        float inner = r0 + (s.Depth - 1) * ring, outer = inner + ring;
        var p = new GraphicsPath();
        p.AddArc(cx - outer, cy - outer, 2 * outer, 2 * outer, s.Start - 90, s.Sweep);
        p.AddArc(cx - inner, cy - inner, 2 * inner, 2 * inner, s.Start - 90 + s.Sweep, -s.Sweep);
        p.CloseFigure();
        return p;
    }

    Color SegColor(Seg s)
    {
        Color c = s.Item == null ? UI.Mix(UI.Back, UI.Muted, 0.35f) : UI.Mix(UI.ColorOf(s.Item), UI.Back, (s.Depth - 1) * 0.14f);
        if (s != hover) return c;
        return UI.Dark ? UI.Mix(c, Color.White, 0.3f) : UI.Mix(c, Color.Black, 0.2f);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        g.Clear(UI.Back);
        if (root == null) return;
        float cx, cy, r0, ring;
        Geo(out cx, out cy, out r0, out ring);
        if (r0 < 10) return;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        using (var sep = new Pen(UI.Back, 1f))
            foreach (var s in segs)
                using (var p = SegPath(s, cx, cy, r0, ring))
                using (var b = new SolidBrush(SegColor(s)))
                {
                    g.FillPath(b, p);
                    g.DrawPath(sep, p);
                }
        using (var b = new SolidBrush(hoverCenter && root.Parent != null ? UI.Hover : UI.Panel))
            g.FillEllipse(b, cx - r0 + 3, cy - r0 + 3, 2 * r0 - 6, 2 * r0 - 6);

        string title, big, small;
        if (hover != null)
        {
            title = hover.Item == null ? UI.N(hover.Count) + " smaller items" : Item.Name(hover.Item);
            big = UI.Fmt(hover.Size);
            small = UI.Pct(hover.Size, root.Size) + (hover.Item != null ? ", " + UI.CatText(hover.Item) : "");
        }
        else
        {
            title = root.Name; big = UI.Fmt(root.Size);
            small = root.Parent != null ? "Double-click here to go up" : UI.N(root.Files) + " files";
        }
        int w = (int)(r0 * 1.5f), x = (int)(cx - w / 2f), h3 = (int)(r0 * 0.42f);
        var flags = TextFormatFlags.HorizontalCenter | TextFormatFlags.EndEllipsis | TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix;
        TextRenderer.DrawText(g, title, UI.Bold, new Rectangle(x, (int)cy - h3 - h3 / 2, w, h3), UI.Ink, flags | TextFormatFlags.Bottom);
        TextRenderer.DrawText(g, big, UI.Big, new Rectangle(x, (int)cy - h3 / 2, w, h3), UI.Ink, flags | TextFormatFlags.VerticalCenter);
        TextRenderer.DrawText(g, small, UI.Small, new Rectangle(x, (int)cy + h3 / 2, w, h3), UI.Muted, flags);
        UI.Legend(g, root, UI.S(10), UI.S(8));
    }

    Seg Hit(Point p, out bool center)
    {
        center = false;
        if (root == null) return null;
        float cx, cy, r0, ring;
        Geo(out cx, out cy, out r0, out ring);
        double dx = p.X - cx, dy = p.Y - cy, r = Math.Sqrt(dx * dx + dy * dy);
        if (r < r0) { center = true; return null; }
        if (r > r0 + MaxDepth * ring) return null;
        int depth = (int)((r - r0) / ring) + 1;
        double ang = Math.Atan2(dy, dx) * 180 / Math.PI + 90;
        if (ang < 0) ang += 360;
        foreach (var s in segs) if (s.Depth == depth && ang >= s.Start && ang < s.Start + s.Sweep) return s;
        return null;
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        bool c;
        var h = Hit(e.Location, out c);
        if (h != hover || c != hoverCenter) { hover = h; hoverCenter = c; Invalidate(); }
        Cursor = (h != null && h.Item != null) || (c && root != null && root.Parent != null) ? Cursors.Hand : Cursors.Default;
        base.OnMouseMove(e);
    }

    protected override void OnMouseLeave(EventArgs e) { hover = null; hoverCenter = false; Invalidate(); base.OnMouseLeave(e); }

    protected override void OnMouseClick(MouseEventArgs e)
    {
        bool c;
        var h = Hit(e.Location, out c);
        object it = h != null ? h.Item : (c ? root : null);
        if (it == null) return;
        if (e.Button == MouseButtons.Left && Picked != null) Picked(it);
        if (e.Button == MouseButtons.Right && Menu != null) Menu(it, e.Location);
    }

    protected override void OnMouseDoubleClick(MouseEventArgs e)
    {
        if (e.Button != MouseButtons.Left) return;
        bool c;
        var h = Hit(e.Location, out c);
        if (c) { if (GoUp != null) GoUp(); }
        else if (h != null && h.Item != null && Opened != null) Opened(h.Item);
    }
}

// ===================== Blocks (treemap) =====================

class TreemapView : Control
{
    public event Action<object> Picked, Opened;
    public event Action<object, Point> Menu;

    class Tile { public RectangleF R; public object Item; }
    DirNode root;
    Bitmap bmp;
    List<Tile> tiles = new List<Tile>();
    Tile hover;
    Pen frame = new Pen(UI.Frame), tileBorder = new Pen(UI.Back);
    int InfoH { get { return UI.S(26); } }

    public TreemapView() { DoubleBuffered = true; }

    public void SetRoot(DirNode r) { root = r; Rebuild(); }

    protected override void OnSizeChanged(EventArgs e) { base.OnSizeChanged(e); if (Visible && root != null) Rebuild(); }

    void Rebuild()
    {
        if (bmp != null) { bmp.Dispose(); bmp = null; }
        tiles.Clear(); hover = null;
        int w = Width, h = Height - InfoH;
        if (root != null && root.Size > 0 && w > 20 && h > 20)
        {
            bmp = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format24bppRgb); // no alpha, so GDI text stays crisp
            using (var g = Graphics.FromImage(bmp))
            {
                frame.Dispose(); tileBorder.Dispose();
                frame = new Pen(UI.Frame); tileBorder = new Pen(UI.Back);
                g.Clear(UI.Back);
                Render(g, root, new RectangleF(0, 0, w, h), 0);
            }
        }
        Invalidate();
    }

    void Render(Graphics g, DirNode n, RectangleF r, int depth)
    {
        var items = Item.Children(n);
        if (items.Count == 0 || r.Width < 1 || r.Height < 1) return;
        var sizes = new long[items.Count];
        for (int i = 0; i < sizes.Length; i++) sizes[i] = Item.Size(items[i]);
        var rects = Squarify.Layout(sizes, r);
        for (int i = 0; i < items.Count; i++)
        {
            var rc = rects[i];
            if (rc.Width * rc.Height < 0.5f) break; // biggest first, so the rest is smaller still
            var it = items[i];
            var d = it as DirNode;
            if (d != null && rc.Width > 8 && rc.Height > 8 && depth < 16)
            {
                tiles.Add(new Tile { R = rc, Item = d });
                bool header = rc.Width > UI.S(70) && rc.Height > UI.S(44);
                int hh = header ? UI.S(17) : 0;
                int shade = UI.Dark ? 44 + Math.Min(depth, 5) * 7 : 242 - Math.Min(depth, 5) * 7;
                using (var b = new SolidBrush(Color.FromArgb(shade, shade, shade))) g.FillRectangle(b, rc);
                if (header)
                    TextRenderer.DrawText(g, d.Name + "   " + UI.Fmt(d.Size), UI.Small, Rectangle.Round(new RectangleF(rc.X + 3, rc.Y + 1, rc.Width - 6, hh)),
                        UI.Ink, TextFormatFlags.EndEllipsis | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
                Render(g, d, new RectangleF(rc.X + 2, rc.Y + 2 + hh, rc.Width - 4, rc.Height - 4 - hh), depth + 1);
                g.DrawRectangle(frame, rc.X, rc.Y, rc.Width - 1, rc.Height - 1);
            }
            else
            {
                var c = UI.ColorOf(it);
                using (var b = new SolidBrush(c)) g.FillRectangle(b, rc);
                if (rc.Width >= 4 && rc.Height >= 4) g.DrawRectangle(tileBorder, rc.X, rc.Y, rc.Width - 1, rc.Height - 1);
                if (rc.Width > UI.S(60) && rc.Height > UI.S(18))
                    TextRenderer.DrawText(g, Item.Name(it), UI.Small, Rectangle.Round(new RectangleF(rc.X + 3, rc.Y + 2, rc.Width - 6, rc.Height - 4)),
                        UI.TextOn(c), TextFormatFlags.EndEllipsis | TextFormatFlags.WordBreak | TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix);
                if (rc.Width * rc.Height >= 6) tiles.Add(new Tile { R = rc, Item = it });
            }
        }
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        g.Clear(UI.Back);
        if (bmp != null) g.DrawImageUnscaled(bmp, 0, 0);
        if (hover != null)
            using (var p = new Pen(UI.Dark ? Color.White : Color.Black, 2f)) g.DrawRectangle(p, hover.R.X + 1, hover.R.Y + 1, hover.R.Width - 2, hover.R.Height - 2);
        if (root == null) return;
        string text = hover == null
            ? "Grey boxes are folders, colours are file types. Click copies a path, double-click opens, right-click for more."
            : Item.PathOf(hover.Item) + "     " + UI.Fmt(Item.Size(hover.Item)) + "  (" + UI.Pct(Item.Size(hover.Item), root.Size) + ")     " + UI.CatText(hover.Item);
        TextRenderer.DrawText(g, text, UI.Font, new Rectangle(UI.S(6), Height - InfoH, Width - UI.S(12), InfoH), UI.Ink,
            TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis);
    }

    Tile Hit(Point p)
    {
        for (int i = tiles.Count - 1; i >= 0; i--) if (tiles[i].R.Contains(p.X, p.Y)) return tiles[i]; // deepest first
        return null;
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        var h = Hit(e.Location);
        if (h != hover) { hover = h; Invalidate(); }
        Cursor = h != null ? Cursors.Hand : Cursors.Default;
        base.OnMouseMove(e);
    }

    protected override void OnMouseLeave(EventArgs e) { hover = null; Invalidate(); base.OnMouseLeave(e); }

    protected override void OnMouseClick(MouseEventArgs e)
    {
        var h = Hit(e.Location);
        if (h == null) return;
        if (e.Button == MouseButtons.Left && Picked != null) Picked(h.Item);
        if (e.Button == MouseButtons.Right && Menu != null) Menu(h.Item, e.Location);
    }

    protected override void OnMouseDoubleClick(MouseEventArgs e)
    {
        var h = Hit(e.Location);
        if (h != null && e.Button == MouseButtons.Left && Opened != null) Opened(h.Item);
    }
}

// ===================== Summary =====================

class SummaryView : UserControl
{
    public event Action<object> Picked, Opened;
    public event Action<object, Control, Point> Menu;
    public Func<object, int> IconFor;
    public Func<DirNode, long> DupWasted;

    DirNode root;
    int cat = -1, hoverCat = -1;
    bool hintMode;
    List<Hint> hints = new List<Hint>();
    List<string> lines = new List<string>();
    List<Rectangle> lineRects = new List<Rectangle>();
    List<KeyValuePair<int, Rectangle>> rows = new List<KeyValuePair<int, Rectangle>>();
    Rectangle catTitle;
    Canvas head = new Canvas();
    SplitContainer splitter = new SplitContainer();
    HeaderInk headerInk;
    ToolStrip bar = new ToolStrip();
    ToolStripButton bBig = new ToolStripButton("Biggest files"), bHints = new ToolStripButton("Cleanup hints"), bAll = new ToolStripButton("Show all types");
    ToolStripLabel note = new ToolStripLabel();
    ListView list = new ListView();

    public SummaryView(ImageList icons)
    {
        head.Location = Point.Empty;
        head.Paint += (s, e) => PaintHead(e.Graphics);
        head.MouseMove += (s, e) =>
        {
            int c = CatAt(e.Location);
            if (c != hoverCat) { hoverCat = c; head.Invalidate(); }
            head.Cursor = c >= 0 ? Cursors.Hand : Cursors.Default;
        };
        head.MouseLeave += (s, e) => { hoverCat = -1; head.Invalidate(); };
        head.MouseClick += (s, e) =>
        {
            int c = CatAt(e.Location);
            if (c < 0) return;
            cat = cat == c ? -1 : c; hintMode = false;
            head.Invalidate(); FillList();
        };

        bar.GripStyle = ToolStripGripStyle.Hidden;
        bar.Dock = DockStyle.Top;
        bar.Padding = new Padding(UI.S(8), UI.S(2), UI.S(8), UI.S(2));
        bBig.Click += (s, e) => { hintMode = false; FillList(); };
        bHints.Click += (s, e) => { hintMode = true; FillList(); };
        bAll.Click += (s, e) => { cat = -1; head.Invalidate(); FillList(); };
        note.Tag = "muted";
        bar.Items.AddRange(new ToolStripItem[] { bBig, bHints, new ToolStripSeparator(), bAll, note });

        list.Dock = DockStyle.Fill;
        list.View = View.Details;
        list.FullRowSelect = true;
        list.HideSelection = false;
        list.BorderStyle = BorderStyle.None;
        list.SmallImageList = icons;
        list.Columns.Add("Name", UI.S(260));
        list.Columns.Add("Size", UI.S(90), HorizontalAlignment.Right);
        list.Columns.Add("Modified", UI.S(95));
        list.Columns.Add("Folder", UI.S(300));
        list.Columns.Add("Type / why", UI.S(360));
        list.MouseClick += (s, e) =>
        {
            var it = list.GetItemAt(e.X, e.Y);
            if (it == null) return;
            if (e.Button == MouseButtons.Left && Picked != null) Picked(it.Tag);
            if (e.Button == MouseButtons.Right && Menu != null) Menu(it.Tag, list, e.Location);
        };
        list.DoubleClick += (s, e) => { if (list.SelectedItems.Count > 0 && Opened != null) Opened(list.SelectedItems[0].Tag); };

        headerInk = new HeaderInk(list);
        // Text on top (scrolls when long), files below; the divider can be dragged.
        splitter.Dock = DockStyle.Fill;
        splitter.Orientation = Orientation.Horizontal;
        splitter.SplitterWidth = UI.S(6);
        splitter.Panel1.AutoScroll = true;
        splitter.Panel1.Controls.Add(head);
        splitter.Panel2.Controls.Add(list);
        splitter.Panel2.Controls.Add(bar);
        Controls.Add(splitter);
    }

    public void Restyle(float ratio)
    {
        BackColor = UI.Back;
        splitter.BackColor = UI.Line;
        splitter.Panel1.BackColor = UI.Back; splitter.Panel2.BackColor = UI.Back;
        splitter.SplitterWidth = UI.S(6);
        Look.Strip(bar);
        Look.List(list, ratio);
        Relayout();
    }

    public void SetRoot(DirNode r)
    {
        if (r != root) cat = -1;
        root = r;
        hints = r != null ? Hints.Find(r) : new List<Hint>();
        BuildLines();
        Relayout();
        FillList();
    }

    void BuildLines()
    {
        lines.Clear();
        if (root == null) return;
        if (root.Size == 0) lines.Add(root.Files == 0 && root.Kids.Count == 0 ? "This folder is empty." : "Everything here is 0 bytes.");
        else
        {
            if (root.Kids.Count > 0 && root.Kids[0].Size > 0)
            {
                var k = root.Kids[0];
                string s = k.Name + " is the biggest folder here: " + UI.Fmt(k.Size) + " (" + UI.Pct(k.Size, root.Size) + ").";
                if (root.Kids.Count > 1 && root.Kids[1].Size > 0) s += " Next is " + root.Kids[1].Name + " with " + UI.Fmt(root.Kids[1].Size) + ".";
                lines.Add(s);
            }
            int mc = root.MainCat();
            lines.Add("Biggest file type: " + Cats.Names[mc].ToLowerInvariant() + ", " + UI.Fmt(root.CatSize[mc]) + " (" +
                UI.Pct(root.CatSize[mc], root.Size) + ") in " + UI.N(root.CatFiles[mc]) + " files.");
            var top = Model.TopFiles(root, -1, 1);
            if (top.Count > 0)
                lines.Add("Biggest file: " + top[0].Name + ", " + UI.Fmt(top[0].Size) + (top[0].Dir != root ? ", in " + Item.Rel(root, top[0].Dir) : "") + ".");
            if (root.OldSize > 0)
                lines.Add(UI.Fmt(root.OldSize) + " (" + UI.Pct(root.OldSize, root.Size) + ") is in files that have not changed for over a year.");
            long hs = 0;
            foreach (var h in hints) hs += Item.Size(h.Item);
            if (hs > 0) lines.Add("Cleanup hints found " + UI.Fmt(hs) + " in caches, temp files and the like. See Cleanup hints below.");
            long dw = DupWasted != null ? DupWasted(root) : -1;
            lines.Add(dw > 0 ? UI.Fmt(dw) + " here is extra copies of the same files (see Duplicates)."
                : dw == 0 ? "No duplicate files were found here."
                : "Duplicates can find copies of the same file.");
        }
        if (root.Denied) lines.Add("Some folders could not be read, so the real total is higher. Run as admin to count them.");
        try
        {
            var di = new DriveInfo(Path.GetPathRoot(root.FullPath));
            if (di.IsReady) lines.Add("Drive " + di.Name.TrimEnd('\\') + " has " + UI.Fmt(di.AvailableFreeSpace) + " free of " + UI.Fmt(di.TotalSize) + ".");
        }
        catch { }
    }

    protected override void OnResize(EventArgs e) { base.OnResize(e); Relayout(); }

    void Relayout()
    {
        lineRects.Clear(); rows.Clear();
        int pad = UI.S(16), w = splitter.Panel1.Width - SystemInformation.VerticalScrollBarWidth;
        if (root == null || w < 100) { head.Height = UI.S(10); head.Invalidate(); return; }
        head.Width = w;
        bool stack = w < UI.S(760);
        int colW = stack ? w - 2 * pad : (w - 3 * pad) / 2;
        int top = pad + UI.S(62), bullet = UI.S(14), y = top;
        foreach (var s in lines)
        {
            var sz = TextRenderer.MeasureText(s, UI.Font, new Size(colW - bullet, int.MaxValue), TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix);
            lineRects.Add(new Rectangle(pad + bullet, y, colW - bullet, sz.Height));
            y += sz.Height + UI.S(7);
        }
        int x2 = stack ? pad : 2 * pad + colW, y2 = stack ? y + UI.S(8) : top;
        catTitle = new Rectangle(x2, y2, colW, UI.S(20));
        y2 += UI.S(24);
        var order = new List<int>();
        for (int i = 0; i < Cats.Count; i++) if (root.CatSize[i] > 0) order.Add(i);
        order.Sort((a, b) => root.CatSize[b].CompareTo(root.CatSize[a]));
        foreach (int c in order) { rows.Add(new KeyValuePair<int, Rectangle>(c, new Rectangle(x2, y2, colW, UI.S(24)))); y2 += UI.S(24); }
        int h = Math.Max(y, y2) + UI.S(8);
        if (head.Height != h) head.Height = h;
        // Give the text the room it needs, but never more than 62 % of the height.
        try { splitter.SplitterDistance = Math.Max(UI.S(60), Math.Min(h + 2, (int)(splitter.Height * 0.62))); } catch { }
        head.Invalidate();
    }

    int CatAt(Point p) { foreach (var kv in rows) if (kv.Value.Contains(p)) return kv.Key; return -1; }

    void PaintHead(Graphics g)
    {
        g.Clear(UI.Back);
        if (root == null) return;
        int pad = UI.S(16), w = head.Width;
        TextRenderer.DrawText(g, root.FullPath, UI.Title, new Rectangle(pad, pad, w - 2 * pad, UI.S(32)), UI.Ink,
            TextFormatFlags.EndEllipsis | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding);
        string sub = UI.Fmt(root.Size) + "     " + UI.N(root.Files) + " files     " + UI.N(root.Folders) + " folders";
        TextRenderer.DrawText(g, sub, UI.Font, new Rectangle(pad, pad + UI.S(34), w - 2 * pad, UI.S(20)), UI.Muted,
            TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding);
        for (int i = 0; i < lines.Count && i < lineRects.Count; i++)
        {
            var r = lineRects[i];
            TextRenderer.DrawText(g, "•", UI.Bold, new Point(r.X - UI.S(14), r.Y), Cats.Colors[1]);
            TextRenderer.DrawText(g, lines[i], UI.Font, r, UI.Ink, TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix);
        }
        if (rows.Count == 0) return;
        TextRenderer.DrawText(g, "What's using the space (click one to list those files)", UI.Bold, catTitle, UI.Ink,
            TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis);
        long max = Math.Max(root.CatSize[rows[0].Key], 1);
        int sq = UI.S(11), nameW = UI.S(150), numW = UI.S(140);
        foreach (var kv in rows)
        {
            int c = kv.Key;
            var r = kv.Value;
            if (c == cat) { using (var b = new SolidBrush(UI.Sel)) g.FillRectangle(b, r); }
            else if (c == hoverCat) { using (var b = new SolidBrush(UI.Hover)) g.FillRectangle(b, r); }
            using (var b = new SolidBrush(Cats.Colors[c])) g.FillRectangle(b, r.X + UI.S(6), r.Y + (r.Height - sq) / 2, sq, sq);
            TextRenderer.DrawText(g, Cats.Names[c], c == cat ? UI.Bold : UI.Font, new Rectangle(r.X + UI.S(24), r.Y, nameW, r.Height), UI.Ink,
                TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis);
            int bx = r.X + UI.S(24) + nameW, bw = Math.Max(0, r.Width - (bx - r.X) - numW - UI.S(8));
            int fill = (int)(bw * (double)root.CatSize[c] / max);
            using (var b = new SolidBrush(UI.Track)) g.FillRectangle(b, bx, r.Y + UI.S(8), bw, r.Height - UI.S(16));
            using (var b = new SolidBrush(Cats.Colors[c])) g.FillRectangle(b, bx, r.Y + UI.S(8), fill, r.Height - UI.S(16));
            var sc = UI.SizeColor(root.CatSize[c]);
            TextRenderer.DrawText(g, UI.Fmt(root.CatSize[c]) + "    " + UI.Pct(root.CatSize[c], root.Size), UI.SizeBold(root.CatSize[c]) ? UI.Bold : UI.Font,
                new Rectangle(r.Right - numW, r.Y, numW - UI.S(6), r.Height), sc.IsEmpty ? UI.Muted : sc,
                TextFormatFlags.VerticalCenter | TextFormatFlags.Right | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix);
        }
    }

    void FillList()
    {
        bBig.Checked = !hintMode; bHints.Checked = hintMode;
        bBig.Text = cat >= 0 ? "Biggest " + Cats.Names[cat].ToLowerInvariant() + " files" : "Biggest files";
        bAll.Visible = cat >= 0;
        bHints.Text = "Cleanup hints (" + hints.Count + ")";
        list.BeginUpdate();
        list.Items.Clear();
        if (root != null)
        {
            if (hintMode) foreach (var h in hints) Add(h.Item, h.Why);
            else foreach (var f in Model.TopFiles(root, cat, 300)) Add(f, Cats.Names[f.Cat]);
        }
        list.EndUpdate();
        note.Text = root == null ? "" : hintMode
            ? (hints.Count == 0 ? "No known caches or temp folders over 20 MB here" : "Folders and files you can usually clear")
            : "The " + list.Items.Count + " biggest, anywhere inside this folder";
    }

    void Add(object it, string why)
    {
        var li = new ListViewItem(Item.Name(it), IconFor != null ? IconFor(it) : -1) { Tag = it };
        li.SubItems.Add(UI.Fmt(Item.Size(it)));
        li.SubItems.Add(UI.Date(Item.Time(it)));
        var d = it as DirNode;
        li.SubItems.Add(Item.Rel(root, d != null ? d.Parent : ((FileEntry)it).Dir));
        li.SubItems.Add(why);
        UI.ColorSize(li, 1, Item.Size(it));
        list.Items.Add(li);
    }
}

// ===================== Duplicates =====================

class DupView : UserControl
{
    public event Action<object> Picked, Opened;
    public event Action<object, Control, Point> Menu;
    public event Action Deleted;
    public Action<string> Status;
    public Func<DirNode> Current;
    public Func<object, int> IconFor;
    public DirNode Scope;

    List<List<FileEntry>> groups;
    int gen;
    bool busy, bulk;
    ToolStrip bar = new ToolStrip();
    ToolStripButton bFind = new ToolStripButton("Find duplicates"), bStop = new ToolStripButton("Stop"),
        bMark = new ToolStripButton("Check extra copies"), bDelete = new ToolStripButton("Delete checked");
    ToolStripComboBox minBox = new ToolStripComboBox();
    ToolStripLabel info = new ToolStripLabel();
    ListView list = new ListView();
    HeaderInk headerInk;
    System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = 300 };
    static readonly long[] mins = { 1, 100L << 10, 1L << 20, 10L << 20, 100L << 20 };

    public DupView(ImageList icons)
    {
        bar.GripStyle = ToolStripGripStyle.Hidden;
        bar.Dock = DockStyle.Top;
        bar.Padding = new Padding(UI.S(8), UI.S(2), UI.S(8), UI.S(2));
        minBox.DropDownStyle = ComboBoxStyle.DropDownList;
        minBox.Items.AddRange(new object[] { "Any size", "100 KB and up", "1 MB and up", "10 MB and up", "100 MB and up" });
        minBox.SelectedIndex = 2;
        minBox.ToolTipText = "Only compare files at least this big";
        bFind.Font = UI.Bold;
        bFind.Click += delegate { Find(); };
        bStop.Visible = false;
        bStop.Click += delegate { Dupes.Cancel = true; };
        bMark.ToolTipText = "Checks every copy except the oldest one in each set";
        bMark.Click += delegate { MarkExtras(); };
        bDelete.Click += delegate { DeleteChecked(); };
        info.Tag = "muted";
        bar.Items.AddRange(new ToolStripItem[] { bFind, minBox, bStop, new ToolStripSeparator(), bMark, bDelete, new ToolStripSeparator(), info });

        list.Dock = DockStyle.Fill;
        list.View = View.Details;
        list.CheckBoxes = true;
        list.FullRowSelect = true;
        list.ShowGroups = true;
        list.HideSelection = false;
        list.BorderStyle = BorderStyle.None;
        list.SmallImageList = icons;
        list.Columns.Add("Name", UI.S(260));
        list.Columns.Add("Folder", UI.S(420));
        list.Columns.Add("Size", UI.S(90), HorizontalAlignment.Right);
        list.Columns.Add("Modified", UI.S(95));
        list.ItemChecked += delegate { if (!bulk) UpdateChecked(); };
        list.MouseClick += (s, e) =>
        {
            var it = list.GetItemAt(e.X, e.Y);
            if (it == null) return;
            if (e.Button == MouseButtons.Left && Picked != null) Picked(it.Tag);
            if (e.Button == MouseButtons.Right && Menu != null) Menu(it.Tag, list, e.Location);
        };
        list.DoubleClick += (s, e) => { if (list.SelectedItems.Count > 0 && Opened != null) Opened(list.SelectedItems[0].Tag); };
        timer.Tick += delegate
        {
            if (Status != null) Status("Comparing files...   " + UI.N(Dupes.Checked) + " checked, " + UI.Fmt(Dupes.Read) + " read");
        };

        headerInk = new HeaderInk(list);
        Controls.Add(list);
        Controls.Add(bar);
        UpdateChecked();
    }

    public void Restyle(float ratio)
    {
        BackColor = UI.Back;
        Look.Strip(bar);
        bFind.Font = UI.Bold;
        minBox.Font = UI.Font;
        minBox.ComboBox.BackColor = UI.Panel;
        minBox.ComboBox.ForeColor = UI.Ink;
        minBox.FlatStyle = FlatStyle.Flat;
        minBox.Size = new Size(UI.S(140), minBox.Height);
        Look.List(list, ratio);
    }

    public void ShowFor(DirNode d)
    {
        bFind.Text = "Find duplicates in " + d.Name;
        if (groups != null) Reload();
        else info.Text = "Compares file contents, not names. Nothing is deleted without asking.";
    }

    public void Clear()
    {
        gen++;
        if (busy) Dupes.Cancel = true;
        groups = null; Scope = null;
        list.Items.Clear(); list.Groups.Clear();
        info.Text = "";
        UpdateChecked();
    }

    void Find()
    {
        var dir = Current();
        if (dir == null || busy) return;
        busy = true;
        Dupes.Cancel = false;
        int my = ++gen;
        long min = mins[Math.Max(0, minBox.SelectedIndex)];
        SetBusy(true);
        timer.Start();
        Task.Factory.StartNew(() => Dupes.Find(dir, min)).ContinueWith(t =>
        {
            try
            {
                BeginInvoke(new Action(() =>
                {
                    busy = false; timer.Stop(); SetBusy(false);
                    if (my != gen) return;
                    if (t.IsFaulted) { Status("Duplicate search failed: " + t.Exception.InnerException.Message); return; }
                    groups = t.Result; Scope = dir;
                    Reload();
                    Status(Dupes.Cancel ? "Duplicate search stopped, showing what it found so far" : "Duplicate search finished");
                }));
            }
            catch { }
        });
    }

    void SetBusy(bool b)
    {
        bFind.Enabled = !b; minBox.Enabled = !b; bStop.Visible = b;
        UpdateChecked();
    }

    public long WastedUnder(DirNode d)
    {
        if (groups == null || Scope == null || !Item.IsUnder(d, Scope)) return -1;
        long w = 0;
        foreach (var g in groups)
        {
            int inside = 0, alive = 0;
            foreach (var f in g)
            {
                if (Model.Gone(f)) continue;
                alive++;
                if (Item.IsUnder(f.Dir, d)) inside++;
            }
            if (inside > 0 && alive > 1) w += (inside == alive ? inside - 1 : inside) * g[0].Size;
        }
        return w;
    }

    public void Reload()
    {
        if (groups == null) return;
        var kept = new List<List<FileEntry>>();
        foreach (var g in groups)
        {
            var alive = g.FindAll(f => !Model.Gone(f));
            if (alive.Count > 1) kept.Add(alive);
        }
        groups = kept;
        bulk = true;
        list.BeginUpdate();
        list.Items.Clear(); list.Groups.Clear();
        long wasted = 0;
        int shown = 0;
        foreach (var g in groups)
        {
            wasted += Dupes.Wasted(g);
            if (shown++ >= 1000) continue;
            var lg = new ListViewGroup(g.Count + " copies   ·   " + UI.Fmt(g[0].Size) + " each   ·   " + UI.Fmt(Dupes.Wasted(g)) + " extra   ·   " + g[0].Name);
            list.Groups.Add(lg);
            foreach (var f in g)
            {
                var li = new ListViewItem(f.Name, IconFor != null ? IconFor(f) : -1) { Tag = f, Group = lg };
                li.SubItems.Add(f.Dir.FullPath);
                li.SubItems.Add(UI.Fmt(f.Size));
                li.SubItems.Add(UI.Date(f.Time));
                UI.ColorSize(li, 2, f.Size);
                list.Items.Add(li);
            }
        }
        list.EndUpdate();
        bulk = false;
        info.Text = groups.Count == 0 ? "No duplicates in " + Scope.FullPath
            : UI.N(groups.Count) + " sets of copies in " + Scope.Name + ", " + UI.Fmt(wasted) + " in extra copies" +
              (groups.Count > 1000 ? " (showing the biggest 1 000)" : "");
        UpdateChecked();
    }

    void MarkExtras()
    {
        bulk = true;
        foreach (ListViewGroup lg in list.Groups)
        {
            ListViewItem keep = null;
            foreach (ListViewItem li in lg.Items)
                if (keep == null || ((FileEntry)li.Tag).Time < ((FileEntry)keep.Tag).Time) keep = li;
            foreach (ListViewItem li in lg.Items) li.Checked = li != keep;
        }
        bulk = false;
        UpdateChecked();
    }

    void UpdateChecked()
    {
        int n = 0;
        long s = 0;
        foreach (ListViewItem li in list.CheckedItems) { n++; s += ((FileEntry)li.Tag).Size; }
        bDelete.Text = n == 0 ? "Delete checked" : "Delete " + UI.N(n) + " checked (" + UI.Fmt(s) + ")";
        bDelete.Enabled = n > 0 && !busy;
        bMark.Enabled = list.Items.Count > 0 && !busy;
    }

    void DeleteChecked()
    {
        var sel = new List<FileEntry>();
        long size = 0;
        foreach (ListViewItem li in list.CheckedItems) { var f = (FileEntry)li.Tag; sel.Add(f); size += f.Size; }
        if (sel.Count == 0) return;
        int allChecked = 0;
        foreach (ListViewGroup lg in list.Groups)
        {
            bool all = lg.Items.Count > 0;
            foreach (ListViewItem li in lg.Items) if (!li.Checked) { all = false; break; }
            if (all) allChecked++;
        }
        string msg = "Move " + UI.N(sel.Count) + " files (" + UI.Fmt(size) + ") to the Recycle Bin?";
        if (allChecked > 0) msg += "\n\nWarning: in " + allChecked + " set(s) every copy is checked, so no copy of those files would be left.";
        if (MessageBox.Show(this, msg, "Delete duplicates", MessageBoxButtons.YesNo,
                allChecked > 0 ? MessageBoxIcon.Warning : MessageBoxIcon.Question) != DialogResult.Yes) return;
        Cursor = Cursors.WaitCursor;
        int failed = 0;
        foreach (var f in sel) if (!Model.Recycle(f)) failed++;
        Cursor = Cursors.Default;
        Reload();
        if (Deleted != null) Deleted();
        if (Status != null)
            Status("Moved " + UI.N(sel.Count - failed) + " files to the Recycle Bin" + (failed > 0 ? ", " + failed + " could not be deleted" : ""));
    }
}

// ===================== Main window =====================

class Sorter : IComparer
{
    public int Col = 1;
    public bool Desc = true;
    public int Compare(object x, object y)
    {
        var lx = (ListViewItem)x; var ly = (ListViewItem)y;
        object a = lx.Tag, b = ly.Tag;
        bool da = a is DirNode, db = b is DirNode;
        int r;
        if (Col == 0)
        {
            if (da != db) return da ? -1 : 1;
            r = string.Compare(lx.Text, ly.Text, StringComparison.CurrentCultureIgnoreCase);
        }
        else if (Col == 3) r = (da ? ((DirNode)a).Files : 0).CompareTo(db ? ((DirNode)b).Files : 0);
        else if (Col == 4) r = Item.Time(a).CompareTo(Item.Time(b));
        else if (Col == 5) r = string.Compare(lx.SubItems[5].Text, ly.SubItems[5].Text, StringComparison.CurrentCultureIgnoreCase);
        else r = Item.Size(a).CompareTo(Item.Size(b));
        return Desc ? -r : r;
    }
}

class MainForm : Form, IMessageFilter
{
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int value, int size);
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct SHFILEINFO
    {
        public IntPtr hIcon; public int iIcon; public uint dwAttributes;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szDisplayName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 80)] public string szTypeName;
    }
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr SHGetFileInfo(string path, uint attr, ref SHFILEINFO info, uint cb, uint flags);
    [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);

    const int MaxListRows = 5000;
    static readonly string[] ViewNames = { "Summary", "List", "Circle", "Blocks", "Duplicates" };

    string rootPath;
    DirNode rootNode;
    bool scanning;
    object lastPicked;
    int view;
    TreeView tree = new TreeView();
    ListView list = new ListView();
    ImageList icons = new ImageList();
    ToolStripLabel addr = new ToolStripLabel();
    ToolStripStatusLabel status = new ToolStripStatusLabel();
    ToolStripProgressBar progress = new ToolStripProgressBar();
    ToolStripButton copyToggle = new ToolStripButton("Click copies path"), adminBtn = new ToolStripButton("Run as admin");
    ToolStripButton[] viewButtons = new ToolStripButton[5];
    Control[] views;
    SummaryView summary;
    SunburstView circle;
    TreemapView blocks;
    DupView dups;
    ContextMenuStrip menu = new ContextMenuStrip();
    ToolStrip bar = new ToolStrip();
    StatusStrip strip = new StatusStrip();
    SplitContainer split;
    ToolStripButton zoomOut = new ToolStripButton("A−"), zoomIn = new ToolStripButton("A+"), darkBtn = new ToolStripButton("Dark mode");
    ToolStripLabel zoomLbl = new ToolStripLabel();
    int darkSetting = -1; // -1 follows Windows, 0 light, 1 dark
    System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
    Sorter sorter = new Sorter();
    Dictionary<string, KeyValuePair<int, string>> iconCache = new Dictionary<string, KeyValuePair<int, string>>();
    int folderIcon;

    DirNode CurrentDir { get { return tree.SelectedNode != null ? (DirNode)tree.SelectedNode.Tag : null; } }

    public MainForm(string path)
    {
        rootPath = path;
        using (var g = CreateGraphics()) UI.Dpi = g.DpiX / 96f;
        LoadSettings();
        Text = "Folder sizes - " + path;
        Width = (int)(1300 * UI.Dpi); Height = (int)(820 * UI.Dpi);
        StartPosition = FormStartPosition.CenterScreen;
        try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

        icons.ColorDepth = ColorDepth.Depth32Bit;
        ReloadIcons();

        // Toolbar
        bar.GripStyle = ToolStripGripStyle.Hidden;
        bar.Padding = new Padding(UI.S(4));
        var up = new ToolStripButton("↑  Up") { ToolTipText = "Go to the parent folder (Backspace)" };
        up.Click += delegate { GoUp(); };
        var rescan = new ToolStripButton("⟳  Rescan") { ToolTipText = "Scan again (F5)" };
        rescan.Click += delegate { StartScan(); };
        bar.Items.Add(up);
        bar.Items.Add(rescan);
        bar.Items.Add(new ToolStripSeparator());
        for (int i = 0; i < ViewNames.Length; i++)
        {
            int v = i;
            viewButtons[i] = new ToolStripButton(ViewNames[i]) { ToolTipText = ViewNames[i] + " (Ctrl+" + (i + 1) + ")" };
            viewButtons[i].Click += delegate { SetView(v); };
            bar.Items.Add(viewButtons[i]);
        }
        bar.Items.Add(new ToolStripSeparator());
        copyToggle.CheckOnClick = true;
        copyToggle.ToolTipText = "When on, clicking any file or folder copies its full path";
        copyToggle.CheckedChanged += delegate { SaveSettings(); };
        var explorer = new ToolStripButton("Open in Explorer") { ToolTipText = "Opens the folder, or shows the item you clicked last" };
        explorer.Click += delegate { ShowInExplorer(lastPicked ?? CurrentDir); };
        adminBtn.Visible = false;
        adminBtn.ToolTipText = "Some folders could not be read. Scan again with admin rights.";
        try { adminBtn.Image = SystemIcons.Shield.ToBitmap(); } catch { }
        adminBtn.Click += delegate { RunAsAdmin(); };
        bar.Items.Add(copyToggle);
        bar.Items.Add(explorer);
        bar.Items.Add(adminBtn);
        bar.Items.Add(new ToolStripSeparator());
        zoomOut.ToolTipText = "Smaller (Ctrl + minus, or Ctrl + mouse wheel)";
        zoomIn.ToolTipText = "Bigger (Ctrl + plus, or Ctrl + mouse wheel)";
        zoomLbl.ToolTipText = "Zoom. Ctrl + 0 resets it.";
        zoomOut.Click += delegate { ZoomTo(UI.Zoom - 0.1f); };
        zoomIn.Click += delegate { ZoomTo(UI.Zoom + 0.1f); };
        darkBtn.ToolTipText = "Switch between dark and light";
        darkBtn.Click += delegate { darkSetting = UI.Dark ? 0 : 1; UI.SetDark(darkSetting == 1); ApplyLook(1f); SaveSettings(); };
        bar.Items.Add(zoomOut);
        bar.Items.Add(zoomLbl);
        bar.Items.Add(zoomIn);
        bar.Items.Add(darkBtn);
        bar.Items.Add(new ToolStripSeparator());
        bar.Items.Add(addr);

        // Tree (left)
        tree.Dock = DockStyle.Fill;
        tree.ImageList = icons;
        tree.ShowLines = false;
        tree.HideSelection = false;
        tree.FullRowSelect = true;
        tree.HotTracking = true;
        tree.BorderStyle = BorderStyle.None;
        tree.ItemHeight = UI.S(24);
        tree.BeforeExpand += Tree_BeforeExpand;
        tree.AfterSelect += delegate { lastPicked = null; ShowCurrent(); };
        tree.NodeMouseClick += (s, e) =>
        {
            if (e.Button == MouseButtons.Left) Pick(e.Node.Tag);
            if (e.Button == MouseButtons.Right) ShowMenu(e.Node.Tag, tree, e.Location);
        };

        // Views (right)
        list.Dock = DockStyle.Fill;
        list.View = View.Details;
        list.FullRowSelect = true;
        list.SmallImageList = icons;
        list.BorderStyle = BorderStyle.None;
        list.HideSelection = false;
        list.Columns.Add("Name", UI.S(260));
        list.Columns.Add("Size", UI.S(90), HorizontalAlignment.Right);
        list.Columns.Add("% of folder", UI.S(170));
        list.Columns.Add("Files", UI.S(80), HorizontalAlignment.Right);
        list.Columns.Add("Last changed", UI.S(100));
        list.Columns.Add("Type", UI.S(160));
        list.ListViewItemSorter = sorter;
        list.OwnerDraw = true; // only for the % bar column, everything else draws itself
        list.DrawColumnHeader += (s, e) =>
        {
            using (var b = new SolidBrush(UI.Panel)) e.Graphics.FillRectangle(b, e.Bounds);
            using (var p = new Pen(UI.Line)) e.Graphics.DrawLine(p, e.Bounds.Right - 1, e.Bounds.Y + 4, e.Bounds.Right - 1, e.Bounds.Bottom - 4);
            var flags = TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix |
                (e.Header.TextAlign == HorizontalAlignment.Right ? TextFormatFlags.Right : TextFormatFlags.Left);
            TextRenderer.DrawText(e.Graphics, e.Header.Text, list.Font, Rectangle.Inflate(e.Bounds, -UI.S(6), 0), UI.Ink, flags);
        };
        list.DrawSubItem += (s, e) =>
        {
            if (e.ColumnIndex == 1)
            {
                long sz = Item.Size(e.Item.Tag);
                var sc = UI.SizeColor(sz);
                if (sc.IsEmpty) { e.DrawDefault = true; return; }
                using (var bg = new SolidBrush(e.Item.Selected ? UI.Sel : list.BackColor)) e.Graphics.FillRectangle(bg, e.Bounds);
                TextRenderer.DrawText(e.Graphics, e.SubItem.Text, UI.SizeBold(sz) ? UI.Bold : list.Font, Rectangle.Inflate(e.Bounds, -UI.S(6), 0), sc,
                    TextFormatFlags.Right | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix);
                return;
            }
            if (e.ColumnIndex != 2 || CurrentDir == null) { e.DrawDefault = true; return; }
            var r = e.Bounds;
            using (var bg = new SolidBrush(e.Item.Selected ? UI.Sel : list.BackColor)) e.Graphics.FillRectangle(bg, r);
            long size = Item.Size(e.Item.Tag);
            double frac = size / (double)Math.Max(CurrentDir.Size, 1);
            int tw = UI.S(52);
            TextRenderer.DrawText(e.Graphics, e.SubItem.Text, list.Font, new Rectangle(r.X, r.Y, tw, r.Height), UI.Ink,
                TextFormatFlags.Right | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix);
            var pctBar = new Rectangle(r.X + tw + UI.S(8), r.Y + UI.S(6), Math.Max(0, r.Width - tw - UI.S(16)), Math.Max(2, r.Height - UI.S(12)));
            using (var b = new SolidBrush(UI.Track)) e.Graphics.FillRectangle(b, pctBar);
            using (var b = new SolidBrush(UI.ColorOf(e.Item.Tag))) e.Graphics.FillRectangle(b, pctBar.X, pctBar.Y, (int)(pctBar.Width * frac), pctBar.Height);
        };
        list.ColumnClick += (s, e) =>
        {
            if (sorter.Col == e.Column) sorter.Desc = !sorter.Desc;
            else { sorter.Col = e.Column; sorter.Desc = e.Column != 0 && e.Column != 5; }
            list.Sort();
        };
        list.MouseClick += (s, e) =>
        {
            var it = list.GetItemAt(e.X, e.Y);
            if (it == null) return;
            if (e.Button == MouseButtons.Left) Pick(it.Tag);
            if (e.Button == MouseButtons.Right) ShowMenu(it.Tag, list, e.Location);
        };
        list.DoubleClick += delegate { if (list.SelectedItems.Count > 0) Open(list.SelectedItems[0].Tag); };
        list.KeyDown += (s, e) => { if (e.KeyCode == Keys.Enter && list.SelectedItems.Count > 0) Open(list.SelectedItems[0].Tag); };

        dups = new DupView(icons) { Current = () => CurrentDir, Status = t => status.Text = t, IconFor = IconFor };
        dups.Picked += Pick; dups.Opened += Open; dups.Menu += ShowMenu;
        dups.Deleted += AfterDelete;
        summary = new SummaryView(icons) { IconFor = IconFor, DupWasted = d => dups.WastedUnder(d) };
        summary.Picked += Pick; summary.Opened += Open; summary.Menu += ShowMenu;
        circle = new SunburstView();
        circle.Picked += Pick; circle.Opened += Open; circle.GoUp += GoUp;
        circle.Menu += (it, p) => ShowMenu(it, circle, p);
        blocks = new TreemapView();
        blocks.Picked += Pick; blocks.Opened += Open;
        blocks.Menu += (it, p) => ShowMenu(it, blocks, p);
        views = new Control[] { summary, list, circle, blocks, dups };

        split = new SplitContainer { Dock = DockStyle.Fill, FixedPanel = FixedPanel.Panel1, SplitterWidth = UI.S(5) };
        split.Panel1.Controls.Add(tree);
        foreach (var v in views) { v.Dock = DockStyle.Fill; v.Visible = false; split.Panel2.Controls.Add(v); }

        status.Spring = true;
        status.TextAlign = ContentAlignment.MiddleLeft;
        progress.Style = ProgressBarStyle.Marquee;
        progress.Visible = false;
        strip.Items.Add(status);
        strip.Items.Add(progress);

        Controls.Add(split);
        Controls.Add(bar);
        Controls.Add(strip);
        split.BringToFront();

        timer.Interval = 200;
        timer.Tick += delegate { status.Text = "Scanning...  " + Scanner.Folders.ToString("N0") + " folders"; };

        Application.AddMessageFilter(this);
        FormClosed += delegate { Application.RemoveMessageFilter(this); };
        Shown += delegate
        {
            split.SplitterDistance = UI.S(330);
            ApplyLook(1f);
            SetView(view);
            StartScan();
        };
    }

    // ---------- settings ----------

    void LoadSettings()
    {
        try
        {
            using (var k = Registry.CurrentUser.CreateSubKey(@"Software\FolderSizes"))
            {
                view = Math.Max(0, Math.Min(ViewNames.Length - 1, (int)k.GetValue("View", 0)));
                copyToggle.Checked = (int)k.GetValue("CopyOnClick", 1) == 1;
                UI.SetZoom((int)k.GetValue("Zoom", 125) / 100f);
                darkSetting = (int)k.GetValue("Dark", -1);
            }
        }
        catch { copyToggle.Checked = true; UI.SetZoom(1.25f); }
        UI.SetDark(darkSetting == -1 ? UI.WindowsIsDark() : darkSetting == 1);
    }

    void SaveSettings()
    {
        try
        {
            using (var k = Registry.CurrentUser.CreateSubKey(@"Software\FolderSizes"))
            {
                k.SetValue("View", view);
                k.SetValue("CopyOnClick", copyToggle.Checked ? 1 : 0);
                k.SetValue("Zoom", (int)Math.Round(UI.Zoom * 100));
                k.SetValue("Dark", darkSetting);
            }
        }
        catch { }
    }

    // ---------- icons ----------

    KeyValuePair<int, string> GetIcon(string ext, bool dir)
    {
        string key = dir ? "<dir>" : ext.ToLowerInvariant();
        KeyValuePair<int, string> v;
        if (iconCache.TryGetValue(key, out v)) return v;
        var info = new SHFILEINFO();
        // SHGFI_ICON | SHGFI_USEFILEATTRIBUTES | SHGFI_TYPENAME, plus SHGFI_SMALLICON unless zoomed past small size
        uint flags = 0x100 | 0x10 | 0x400 | (icons.ImageSize.Width > 20 ? 0u : 0x1u);
        try { SHGetFileInfo(dir ? "folder" : "file" + ext, dir ? 0x10u : 0x80u, ref info, (uint)Marshal.SizeOf(info), flags); }
        catch { }
        int idx = -1;
        if (info.hIcon != IntPtr.Zero)
        {
            // ToBitmap keeps the alpha channel; adding the Icon directly gave a black square behind it
            using (var ic = Icon.FromHandle(info.hIcon)) icons.Images.Add(ic.ToBitmap());
            DestroyIcon(info.hIcon);
            idx = icons.Images.Count - 1;
        }
        string type = string.IsNullOrEmpty(info.szTypeName) ? (dir ? "Folder" : ext + " file") : info.szTypeName;
        v = new KeyValuePair<int, string>(idx, type);
        iconCache[key] = v;
        return v;
    }

    void ReloadIcons()
    {
        icons.Images.Clear();
        iconCache.Clear();
        int size = (int)Math.Round(16 * UI.Scale);
        icons.ImageSize = new Size(size, size);
        folderIcon = GetIcon("folder", true).Key;
    }

    // ---------- zoom and theme ----------

    void ZoomTo(float z)
    {
        float old = UI.Zoom;
        UI.SetZoom((float)Math.Round(z, 2));
        if (Math.Abs(UI.Zoom - old) < 0.001f) return;
        ApplyLook(UI.Zoom / old);
        SaveSettings();
    }

    void ApplyLook(float ratio)
    {
        ToolStripManager.Renderer = new ThemeRenderer();
        BackColor = UI.Back; ForeColor = UI.Ink; Font = UI.Font;
        Look.Strip(bar); Look.Strip(strip); Look.Strip(menu);
        bar.Padding = new Padding(UI.S(4));
        tree.BackColor = UI.Back; tree.ForeColor = UI.Ink; tree.Font = UI.Font;
        tree.ItemHeight = UI.S(24);
        Look.Theme(tree.Handle, UI.Dark ? "DarkMode_Explorer" : "Explorer");
        Look.List(list, ratio);
        split.BackColor = UI.Line;
        split.Panel1.BackColor = UI.Back; split.Panel2.BackColor = UI.Back;
        if (ratio != 1f) split.SplitterDistance = (int)(split.SplitterDistance * ratio);
        summary.Restyle(ratio);
        dups.Restyle(ratio);
        circle.Invalidate();
        ReloadIcons();
        zoomLbl.Text = (int)Math.Round(UI.Zoom * 100) + " %";
        darkBtn.Checked = UI.Dark;
        int dark = UI.Dark ? 1 : 0;
        try { DwmSetWindowAttribute(Handle, 20, ref dark, 4); } catch { } // dark title bar
        foreach (TreeNode n in tree.Nodes) RefreshNodeImages(n);
        ShowCurrent();
        Invalidate(true);
    }

    void RefreshNodeImages(TreeNode n)
    {
        n.ImageIndex = n.SelectedImageIndex = folderIcon;
        var d = n.Tag as DirNode;
        if (d != null) n.ForeColor = UI.SizeColor(d.Size); // the colours differ between light and dark
        foreach (TreeNode c in n.Nodes) RefreshNodeImages(c);
    }

    public bool PreFilterMessage(ref Message m)
    {
        // Ctrl + mouse wheel anywhere in this window zooms
        if (m.Msg != 0x020A || (Control.ModifierKeys & Keys.Control) == 0 || Form.ActiveForm != this) return false;
        short delta = (short)((m.WParam.ToInt64() >> 16) & 0xFFFF);
        ZoomTo(UI.Zoom + (delta > 0 ? 0.1f : -0.1f));
        return true;
    }

    int IconFor(object it) { return it is DirNode ? folderIcon : GetIcon(Path.GetExtension(((FileEntry)it).Name), false).Key; }
    string TypeOf(object it) { return it is DirNode ? "Folder" : GetIcon(Path.GetExtension(((FileEntry)it).Name), false).Value; }

    // ---------- scanning and navigation ----------

    void StartScan()
    {
        if (scanning) return;
        scanning = true;
        dups.Clear();
        rootNode = null; lastPicked = null;
        tree.Nodes.Clear();
        list.Items.Clear();
        summary.SetRoot(null); circle.SetRoot(null); blocks.SetRoot(null);
        Scanner.Folders = 0;
        addr.Text = rootPath;
        progress.Visible = true;
        adminBtn.Visible = false;
        timer.Start();
        var sw = Stopwatch.StartNew();
        Task.Factory.StartNew(() => Scanner.ScanRoot(rootPath)).ContinueWith(t =>
        {
            if (IsDisposed) return;
            try
            {
                BeginInvoke(new Action(() =>
                {
                    scanning = false;
                    timer.Stop();
                    progress.Visible = false;
                    if (t.IsFaulted) { status.Text = "Scan failed: " + t.Exception.InnerException.Message; return; }
                    rootNode = t.Result;
                    adminBtn.Visible = rootNode.Denied;
                    var tn = MakeNode(rootNode);
                    tree.Nodes.Add(tn);
                    tn.Expand();
                    tree.SelectedNode = tn;
                    Text = "Folder sizes - " + rootPath + "  (" + UI.Fmt(rootNode.Size) + ", scanned in " + sw.Elapsed.TotalSeconds.ToString("0.0") + " s)";
                }));
            }
            catch { }
        });
    }

    string NodeText(DirNode d) { return (d.Parent == null ? d.FullPath : d.Name) + "   (" + UI.Fmt(d.Size) + ")"; }

    TreeNode MakeNode(DirNode d)
    {
        var n = new TreeNode(NodeText(d)) { Tag = d, ImageIndex = folderIcon, SelectedImageIndex = folderIcon, ForeColor = UI.SizeColor(d.Size) };
        if (d.Kids.Count > 0) n.Nodes.Add(new TreeNode("..."));
        return n;
    }

    void Tree_BeforeExpand(object s, TreeViewCancelEventArgs e)
    {
        if (e.Node.Nodes.Count == 1 && e.Node.Nodes[0].Tag == null)
        {
            tree.BeginUpdate();
            e.Node.Nodes.Clear();
            foreach (var k in ((DirNode)e.Node.Tag).Kids) e.Node.Nodes.Add(MakeNode(k));
            tree.EndUpdate();
        }
    }

    void SelectDir(DirNode d)
    {
        if (tree.Nodes.Count == 0 || d == null) return;
        var chain = new List<DirNode>();
        for (var x = d; x != null; x = x.Parent) chain.Add(x);
        chain.Reverse();
        TreeNode tn = tree.Nodes[0];
        for (int i = 1; i < chain.Count; i++)
        {
            tn.Expand();
            TreeNode next = null;
            foreach (TreeNode c in tn.Nodes) if (c.Tag == chain[i]) { next = c; break; }
            if (next == null) break;
            tn = next;
        }
        tree.SelectedNode = tn;
        tn.EnsureVisible();
    }

    void GoUp()
    {
        var d = CurrentDir;
        if (d != null && d.Parent != null) SelectDir(d.Parent);
    }

    void SetView(int v)
    {
        view = v;
        for (int i = 0; i < views.Length; i++)
        {
            views[i].Visible = i == v;
            viewButtons[i].Checked = i == v;
        }
        SaveSettings();
        ShowCurrent();
    }

    void ShowCurrent()
    {
        var d = CurrentDir;
        if (d == null) return;
        addr.Text = d.FullPath;
        status.Text = d.Kids.Count + " folders, " + d.FileList.Count + " files here   |   Total " + UI.Fmt(d.Size) + ", " +
            UI.N(d.Files) + " files inside" + (d.Denied ? "   |   Some folders could not be read" : "");
        if (view == 0) summary.SetRoot(d);
        else if (view == 1) FillList(d);
        else if (view == 2) circle.SetRoot(d);
        else if (view == 3) blocks.SetRoot(d);
        else dups.ShowFor(d);
    }

    void FillList(DirNode d)
    {
        long total = Math.Max(d.Size, 1);
        list.BeginUpdate();
        list.Items.Clear();
        int rows = 0;
        // ponytail: plain ListView caps at MaxListRows; a virtual list is the upgrade if huge folders matter
        foreach (var k in d.Kids) if (rows++ < MaxListRows) AddRow(k, total);
        foreach (var f in d.FileList) if (rows++ < MaxListRows) AddRow(f, total);
        list.Sort();
        list.EndUpdate();
        if (rows > MaxListRows) status.Text += "   |   Showing the biggest " + UI.N(MaxListRows) + " of " + UI.N(rows) + " items";
    }

    void AddRow(object it, long total)
    {
        long size = Item.Size(it);
        var li = new ListViewItem(Item.Name(it), IconFor(it)) { Tag = it };
        li.SubItems.Add(UI.Fmt(size));
        li.SubItems.Add(UI.Pct(size, total));
        li.SubItems.Add(it is DirNode ? UI.N(((DirNode)it).Files) : "");
        li.SubItems.Add(UI.Date(Item.Time(it)));
        li.SubItems.Add(TypeOf(it));
        list.Items.Add(li);
    }

    // ---------- actions on items ----------

    void Pick(object it)
    {
        if (it == null) return;
        lastPicked = it;
        if (copyToggle.Checked) Copy(Item.PathOf(it));
        else status.Text = Item.PathOf(it) + "   " + UI.Fmt(Item.Size(it));
    }

    void Open(object it)
    {
        var d = it as DirNode;
        if (d != null) { if (d != CurrentDir) SelectDir(d); else ShowInExplorer(d); return; }
        var f = (FileEntry)it;
        if (f.Dir != CurrentDir) SelectDir(f.Dir);
        else ShowInExplorer(f);
    }

    void Copy(string p)
    {
        try { Clipboard.SetText(p); status.Text = "Copied: " + p; }
        catch { status.Text = "Could not use the clipboard, try again"; }
    }

    void ShowInExplorer(object it)
    {
        if (it == null) return;
        string p = Item.PathOf(it);
        try
        {
            if (it is DirNode) Process.Start("explorer.exe", p.Contains(" ") ? "\"" + p + "\"" : p);
            else Process.Start("explorer.exe", "/select,\"" + p + "\"");
        }
        catch (Exception ex) { status.Text = "Could not open Explorer: " + ex.Message; }
    }

    void ShowMenu(object it, Control c, Point p)
    {
        if (it == null) return;
        lastPicked = it;
        menu.Items.Clear();
        var d = it as DirNode;
        if (d == null)
            menu.Items.Add("Open", null, delegate { try { Process.Start(Item.PathOf(it)); } catch (Exception ex) { status.Text = ex.Message; } });
        menu.Items.Add(d != null ? "Open in File Explorer" : "Show in File Explorer", null, delegate { ShowInExplorer(it); });
        if (d != null && d != CurrentDir) menu.Items.Add("Look inside", null, delegate { SelectDir(d); });
        menu.Items.Add("Copy path", null, delegate { Copy(Item.PathOf(it)); });
        menu.Items.Add(new ToolStripSeparator());
        var del = menu.Items.Add("Delete (to Recycle Bin)...", null, delegate { DeleteItem(it); });
        del.Enabled = d == null || d.Parent != null;
        menu.Show(c, p);
    }

    void DeleteItem(object it)
    {
        string what = it is DirNode ? "the folder \"" + Item.Name(it) + "\" and everything in it" : "\"" + Item.Name(it) + "\"";
        if (MessageBox.Show(this, "Move " + what + " (" + UI.Fmt(Item.Size(it)) + ") to the Recycle Bin?", "Delete",
                MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
        string p = Item.PathOf(it);
        Cursor = Cursors.WaitCursor;
        bool ok = Model.Recycle(it);
        Cursor = Cursors.Default;
        if (ok) { lastPicked = null; AfterDelete(); dups.Reload(); }
        status.Text = ok ? "Moved to the Recycle Bin: " + p : "Could not delete " + p;
    }

    void AfterDelete()
    {
        UpdateTreeNodes(tree.Nodes);
        ShowCurrent();
        if (rootNode != null) Text = "Folder sizes - " + rootPath + "  (" + UI.Fmt(rootNode.Size) + ")";
    }

    void UpdateTreeNodes(TreeNodeCollection nodes)
    {
        for (int i = nodes.Count - 1; i >= 0; i--)
        {
            var tn = nodes[i];
            var d = tn.Tag as DirNode;
            if (d == null) continue;
            if (d.Removed)
            {
                for (var s = tree.SelectedNode; s != null; s = s.Parent)
                    if (s == tn) { tree.SelectedNode = tn.Parent; break; }
                tn.Remove();
                continue;
            }
            tn.Text = NodeText(d);
            tn.ForeColor = UI.SizeColor(d.Size);
            UpdateTreeNodes(tn.Nodes);
        }
    }

    void RunAsAdmin()
    {
        try
        {
            Process.Start(new ProcessStartInfo(Application.ExecutablePath, "\"" + rootPath.TrimEnd('\\') + "\"") { Verb = "runas", UseShellExecute = true });
            Close();
        }
        catch { } // the user said no to the admin prompt
    }

    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        if (keyData == Keys.F5) { StartScan(); return true; }
        if (keyData == (Keys.Control | Keys.Oemplus) || keyData == (Keys.Control | Keys.Add)) { ZoomTo(UI.Zoom + 0.1f); return true; }
        if (keyData == (Keys.Control | Keys.OemMinus) || keyData == (Keys.Control | Keys.Subtract)) { ZoomTo(UI.Zoom - 0.1f); return true; }
        if (keyData == (Keys.Control | Keys.D0) || keyData == (Keys.Control | Keys.NumPad0)) { ZoomTo(1f); return true; }
        if (keyData == (Keys.Alt | Keys.Up) || (keyData == Keys.Back && !(ActiveControl is TextBoxBase))) { GoUp(); return true; }
        if (keyData == (Keys.Control | Keys.C) && lastPicked != null) { Copy(Item.PathOf(lastPicked)); return true; }
        for (int i = 0; i < ViewNames.Length; i++)
            if (keyData == (Keys.Control | (Keys.D1 + i))) { SetView(i); return true; }
        return base.ProcessCmdKey(ref msg, keyData);
    }
}

static class Program
{
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

    [STAThread]
    static void Main(string[] args)
    {
        if (args.Length == 2 && args[0] == "--selftest") { Environment.Exit(SelfTest(args[1])); return; }
        // Menu entries pass one quoted path, "Send to" passes one argument per selected item: use the first.
        string path = args.Length == 0 ? Environment.CurrentDirectory : args[0].Trim().Trim('"');
        if (path.Length == 2 && path[1] == ':') path += "\\";
        if (args.Length > 1 && !Directory.Exists(path) && !File.Exists(path)) path = string.Join(" ", args).Trim().Trim('"');
        if (File.Exists(path)) path = Path.GetDirectoryName(path);
        if (!Directory.Exists(path))
        {
            MessageBox.Show("Folder not found:\n" + path, "Folder sizes");
            return;
        }
        try { SetProcessDPIAware(); } catch { }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new MainForm(Path.GetFullPath(path)));
    }

    // FolderSizes.exe --selftest <empty folder>: checks scan totals, duplicate finding, treemap layout and removal.
    static int SelfTest(string dir)
    {
        var log = new List<string>();
        bool ok = true;
        Action<bool, string> check = (c, m) => { log.Add((c ? "PASS " : "FAIL ") + m); if (!c) ok = false; };
        try
        {
            var sub = Path.Combine(dir, "sub");
            Directory.CreateDirectory(sub);
            var rnd = new Random(1);
            var big = new byte[300000];
            rnd.NextBytes(big);
            File.WriteAllBytes(Path.Combine(dir, "a.bin"), big);
            File.WriteAllBytes(Path.Combine(sub, "a_copy.bin"), big);
            var mid = (byte[])big.Clone();
            mid[150000] ^= 1; // same start and end, so only the full hash can tell it apart
            File.WriteAllBytes(Path.Combine(dir, "c_mid.bin"), mid);
            var small = new byte[5000];
            rnd.NextBytes(small);
            File.WriteAllBytes(Path.Combine(dir, "s1.txt"), small);
            File.WriteAllBytes(Path.Combine(sub, "s2.txt"), small);

            var root = Scanner.ScanRoot(dir);
            check(root.Files == 5 && root.Size == 3 * 300000 + 2 * 5000, "scan totals: " + root.Files + " files, " + root.Size + " bytes");
            check(root.Kids.Count == 1 && root.Kids[0].Files == 2 && root.Folders == 1, "subfolder counted");
            check(root.CatSize[5] == 10000 && root.CatSize[Cats.Other] == 900000, "categories by extension");
            var groups = Dupes.Find(root, 1);
            check(groups.Count == 2, "duplicate sets: " + groups.Count);
            check(groups.Count > 0 && groups[0].Count == 2 && groups[0][0].Size == 300000, "big pair first, changed-in-the-middle file left out");
            check(Dupes.Find(root, 10000).Count == 1, "minimum size filter");
            var top = Model.TopFiles(root, 5, 10);
            check(top.Count == 2 && top[0].Size == 5000, "biggest files of one type");

            var sizes = new long[] { 600, 300, 200, 100, 50, 25, 1 };
            var rects = Squarify.Layout(sizes, new RectangleF(0, 0, 300, 200));
            double area = 0;
            bool inside = true;
            foreach (var r in rects)
            {
                area += r.Width * r.Height;
                if (r.X < -0.01 || r.Y < -0.01 || r.Right > 300.01 || r.Bottom > 200.01) inside = false;
            }
            check(Math.Abs(area - 60000) < 1 && inside, "treemap fills its box: " + area.ToString("0.0"));
            check(Math.Abs(rects[0].Width * rects[0].Height - 60000.0 * 600 / 1276) < 1, "treemap areas follow sizes");

            Model.RemoveFile(groups[0][1]);
            check(root.Size == 2 * 300000 + 2 * 5000 && root.Files == 4, "removing a file updates totals");
            Model.RemoveDir(root.Kids[0]);
            check(root.Kids.Count == 0 && root.Folders == 0, "removing a folder updates totals");
        }
        catch (Exception ex) { check(false, "crashed: " + ex); }
        File.WriteAllLines(Path.Combine(dir, "selftest.txt"), log.ToArray());
        return ok ? 0 : 1;
    }
}

'@
Set-Content -Path "$dir\FolderSizes.cs" -Value $source -Encoding UTF8

Write-Host "1/3 Building app..." -ForegroundColor Cyan
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $csc)) { $csc = "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" }
if (-not (Test-Path $csc)) { throw "C# compiler not found. Install .NET Framework 4.8 from Microsoft and run this again." }
Get-Process FolderSizes -ErrorAction SilentlyContinue | Stop-Process -Force
Remove-Item $exe -ErrorAction SilentlyContinue

# Icon: a pie chart in the app's size colours, drawn here so the installer stays one file.
# 32-bit bitmaps for the small sizes (every reader, .NET's Icon class included, takes those), PNG for 256.
Add-Type -AssemblyName System.Drawing
$ico = "$dir\FolderSizes.ico"
$sizes = 16, 20, 24, 32, 48, 64, 256
$pngs = foreach ($n in $sizes) {
    $bmp = New-Object Drawing.Bitmap $n, $n, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    [float]$pad = [Math]::Max(1, $n / 16)
    [float]$start = -90
    foreach ($slice in @(@(160, 'C62828'), @(95, 'F9A825'), @(65, '1E88E5'), @(40, '90A4AE'))) {
        $brush = New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml('#' + $slice[1]))
        $g.FillPie($brush, $pad, $pad, [float]($n - 2 * $pad), [float]($n - 2 * $pad), $start, [float]$slice[0])
        $start += $slice[0]
    }
    # See-through cuts between slices keep them apart at 16 px on light and dark backgrounds alike.
    $g.CompositingMode = 'SourceCopy'
    $gap = New-Object Drawing.Pen ([Drawing.Color]::Transparent), ([Math]::Max(1, $n / 24))
    [float]$c = $n / 2
    foreach ($a in -90, 70, 165, 230) {
        $rad = $a * [Math]::PI / 180
        $g.DrawLine($gap, $c, $c, [float]($c + $c * [Math]::Cos($rad)), [float]($c + $c * [Math]::Sin($rad)))
    }
    $g.Dispose()
    $ms = New-Object IO.MemoryStream
    if ($n -ge 256) {
        $bmp.Save($ms, [Drawing.Imaging.ImageFormat]::Png)
    } else {
        # ICO bitmap entry: BITMAPINFOHEADER (height doubled for the mask), bottom-up BGRA rows, then an all-zero AND mask.
        $bw = New-Object IO.BinaryWriter $ms
        $bw.Write([UInt32]40); $bw.Write([Int32]$n); $bw.Write([Int32]($n * 2)); $bw.Write([UInt16]1); $bw.Write([UInt16]32)
        $bw.Write([UInt32]0); $bw.Write([UInt32]0); $bw.Write([Int32]0); $bw.Write([Int32]0); $bw.Write([UInt32]0); $bw.Write([UInt32]0)
        $data = $bmp.LockBits((New-Object Drawing.Rectangle 0, 0, $n, $n), 'ReadOnly', ([Drawing.Imaging.PixelFormat]::Format32bppArgb))
        $px = New-Object byte[] ($n * $n * 4)
        [Runtime.InteropServices.Marshal]::Copy($data.Scan0, $px, 0, $px.Length)
        $bmp.UnlockBits($data)
        for ($y = $n - 1; $y -ge 0; $y--) { $bw.Write($px, $y * $n * 4, $n * 4) }
        $bw.Write((New-Object byte[] ([Math]::Ceiling($n / 32) * 4 * $n)))
        $bw.Flush()
    }
    $bmp.Dispose()
    , $ms.ToArray()
}
$fs = [IO.File]::Create($ico); $w = New-Object IO.BinaryWriter $fs
$w.Write([UInt16]0); $w.Write([UInt16]1); $w.Write([UInt16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $n = $sizes[$i] % 256   # 0 means 256 in the ICO header
    $w.Write([byte]$n); $w.Write([byte]$n); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([UInt16]1); $w.Write([UInt16]32); $w.Write([UInt32]$pngs[$i].Length); $w.Write([UInt32]$offset)
    $offset += $pngs[$i].Length
}
foreach ($p in $pngs) { $w.Write($p) }
$w.Close()

& $csc /nologo /optimize /target:winexe "/out:$exe" "/win32icon:$ico"/r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Core.dll /r:Microsoft.VisualBasic.dll "$dir\FolderSizes.cs" | Out-Host
if (-not (Test-Path $exe)) { throw "Build failed (see messages above)." }
Write-Host "    OK: $exe" -ForegroundColor Green

Write-Host "2/3 Adding right-click menu..." -ForegroundColor Cyan
$hkcu = [Microsoft.Win32.Registry]::CurrentUser
foreach ($k in 'Directory\shell', 'Directory\Background\shell', 'Drive\shell') {
    $key = $hkcu.CreateSubKey("Software\Classes\$k\FolderSizes")
    $key.SetValue('', 'Show folder sizes')
    $key.SetValue('Icon', "$exe,0")
    $key.Close()
    $cmd = $hkcu.CreateSubKey("Software\Classes\$k\FolderSizes\command")
    $cmd.SetValue('', "`"$exe`" `"%V`"")
    $cmd.Close()
    $check = $hkcu.OpenSubKey("Software\Classes\$k\FolderSizes\command")
    if (-not $check) { throw "Could not write registry key for $k" }
    Write-Host "    OK: $k" -ForegroundColor Green
}

# Explorer keeps a cache of menu entries; without this notice a running Explorer may not show the new item.
Add-Type -Namespace FolderSizesSetup -Name Shell -MemberDefinition '[DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b);'
[FolderSizesSetup.Shell]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)

Write-Host "3/3 Adding 'foldersizes' command for the Explorer address bar..." -ForegroundColor Cyan
$ap = $hkcu.CreateSubKey("Software\Microsoft\Windows\CurrentVersion\App Paths\foldersizes.exe")
$ap.SetValue('', $exe)
$ap.Close()
Write-Host "    OK" -ForegroundColor Green

# Windows 11 26H2 Explorer was seen ignoring per-user menu entries, so also add "Send to > Folder sizes" (always per-user).
$lnk = Join-Path ([Environment]::GetFolderPath('SendTo')) 'Folder sizes.lnk'
$sc = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
$sc.TargetPath = $exe
$sc.Description = 'Show folder sizes'
$sc.Save()
Write-Host "    OK: Send to > Folder sizes" -ForegroundColor Green

# Per-user entries can stay hidden on Windows 11 while the same keys under HKLM show (Microsoft Q&A 1685103).
# Writing HKLM needs admin, so leave a .reg file: double-click it and approve the one UAC prompt.
$exeReg = $exe -replace '\\', '\\'
$reg = @('Windows Registry Editor Version 5.00', '')
foreach ($k in 'Directory\shell', 'Directory\Background\shell', 'Drive\shell') {
    $reg += "[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\$k\FolderSizes]", '@="Show folder sizes"', "`"Icon`"=`"$exeReg,0`"", ''
    $reg += "[HKEY_LOCAL_MACHINE\SOFTWARE\Classes\$k\FolderSizes\command]", "@=`"\`"$exeReg\`" \`"%V\`"`"", ''
}
$allUsersReg = Join-Path $dir 'Add menu for all users.reg'
$reg | Set-Content $allUsersReg -Encoding Unicode
Write-Host "    Menu missing? Double-click: $allUsersReg" -ForegroundColor Yellow

Write-Host ""
Write-Host "Installed!" -ForegroundColor Green
Write-Host "  - In any folder (like C:\): click the address bar, type  foldersizes  and press Enter"
Write-Host "  - Or right-click a folder > Send to (Wyslij do) > Folder sizes"
Write-Host "  - Or Shift + right-click a folder, a drive or empty space > Show folder sizes"
Write-Host "    (Windows 11 normal right-click: it's under 'Show more options')"
}
catch {
    Write-Host ""
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ""
Read-Host "Press Enter to close"
