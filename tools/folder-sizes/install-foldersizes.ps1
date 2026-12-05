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

    public static bool Recycle(object it) { return Delete(it, false); }

    // Moves to the Recycle Bin (or deletes for good), then updates the tree. True only if it is really gone from disk.
    public static bool Delete(object it, bool permanent)
    {
        string p = Item.PathOf(it);
        var d = it as DirNode;
        var how = permanent ? Microsoft.VisualBasic.FileIO.RecycleOption.DeletePermanently : Microsoft.VisualBasic.FileIO.RecycleOption.SendToRecycleBin;
        try
        {
            if (d != null) Microsoft.VisualBasic.FileIO.FileSystem.DeleteDirectory(p, Microsoft.VisualBasic.FileIO.UIOption.OnlyErrorDialogs, how);
            else Microsoft.VisualBasic.FileIO.FileSystem.DeleteFile(p, Microsoft.VisualBasic.FileIO.UIOption.OnlyErrorDialogs, how);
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

// ===================== Temp cleanup =====================

// Deletes old leftovers from the two temp folders only. What keeps it safe: links and junctions are never followed,
// so it can't wander outside them; a file must be untouched AND created over a day ago (an installer unpacking
// right now, even with old dates from its archive, is left alone); files in use or read-only just fail and stay;
// folders go only when already empty and untouched for a day, never the temp folders themselves.
static class TempClean
{
    public const string AdminNote = "Windows' own temp folder (C:\\Windows\\Temp) needs admin rights. Use \"Run as admin\" to include it.";

    public class Scan
    {
        public List<string> Roots = new List<string>();
        public List<FileInfo> Files = new List<FileInfo>();
        public List<DirectoryInfo> Dirs = new List<DirectoryInfo>();
        public long Bytes;
        public bool Denied;
    }

    public static string[] Folders()
    {
        return new[] { Path.GetTempPath(), Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "Temp") };
    }

    public static Scan Find(string[] folders)
    {
        var s = new Scan();
        var cutoff = DateTime.UtcNow.AddDays(-1);
        foreach (var p in folders)
        {
            string root = Path.GetFullPath(p).TrimEnd('\\');
            if (!Directory.Exists(root) || s.Roots.Exists(r => string.Equals(r, root, StringComparison.OrdinalIgnoreCase))) continue;
            s.Roots.Add(root);
            Walk(new DirectoryInfo(root), cutoff, s, true);
        }
        return s;
    }

    static void Walk(DirectoryInfo dir, DateTime cutoff, Scan s, bool isRoot)
    {
        FileSystemInfo[] entries;
        try { entries = dir.GetFileSystemInfos(); }
        catch { if (isRoot) s.Denied = true; return; } // other programs' private subfolders are normal, not worth a note
        foreach (var e in entries)
        {
            if ((e.Attributes & FileAttributes.ReparsePoint) != 0) continue;
            var d = e as DirectoryInfo;
            if (d != null)
            {
                Walk(d, cutoff, s, false); // children first, so emptied folders come before their parents
                if (d.CreationTimeUtc < cutoff && d.LastWriteTimeUtc < cutoff) s.Dirs.Add(d);
                continue;
            }
            var f = (FileInfo)e;
            if ((f.Attributes & FileAttributes.ReadOnly) != 0) continue;
            if (f.LastWriteTimeUtc > cutoff || f.CreationTimeUtc > cutoff) continue;
            s.Files.Add(f);
            s.Bytes += f.Length;
        }
    }

    public static long Delete(Scan s, out int skipped)
    {
        long freed = 0;
        skipped = 0;
        foreach (var f in s.Files)
        {
            try { long len = f.Length; f.Delete(); f.Refresh(); if (f.Exists) skipped++; else freed += len; }
            catch { skipped++; } // in use right now
        }
        foreach (var d in s.Dirs) try { d.Delete(false); } catch { } // only succeeds when empty
        return freed;
    }
}

// ===================== Protected files =====================

// Stops "I deleted Windows" moments. Refused: anything in the Windows folder, the startup/page files and system
// folders at a drive's top, and the folders that hold everything (Users, your profile, AppData, Program Files...)
// as a whole, or any folder containing them. Warned, with No as the default: things inside Program Files,
// ProgramData or AppData (an app or its settings; uninstalling is the safe way) and files Windows marks as system.
static class Safety
{
    public const int Ok = 0, Warn = 1, Block = 2;
    static readonly List<string> blockTree = new List<string>(), blockSelf = new List<string>(), warnTree = new List<string>();
    static readonly string temp = Path.GetTempPath().TrimEnd('\\');
    static readonly string[] driveTop = { "pagefile.sys", "hiberfil.sys", "swapfile.sys", "bootmgr", "BOOTNXT", "DumpStack.log", "DumpStack.log.tmp",
        "System Volume Information", "$Recycle.Bin", "Recovery", "Boot", "EFI", "$WinREAgent", "$SysReset", "$Windows.~BT", "$Windows.~WS", "Config.Msi" };

    static Safety()
    {
        string profile = Sf(Environment.SpecialFolder.UserProfile);
        Add(blockTree, Sf(Environment.SpecialFolder.Windows));
        string[] apps = { Sf(Environment.SpecialFolder.ProgramFiles), Sf(Environment.SpecialFolder.ProgramFilesX86),
            Sf(Environment.SpecialFolder.CommonApplicationData), profile == "" ? "" : Path.Combine(profile, "AppData") };
        foreach (var a in apps) { Add(blockSelf, a); Add(warnTree, a); }
        foreach (var s in new[] { profile, profile == "" ? "" : Path.GetDirectoryName(profile), Sf(Environment.SpecialFolder.ApplicationData),
            Sf(Environment.SpecialFolder.LocalApplicationData), Sf(Environment.SpecialFolder.Desktop), Sf(Environment.SpecialFolder.MyDocuments),
            Sf(Environment.SpecialFolder.MyPictures), Sf(Environment.SpecialFolder.MyMusic), Sf(Environment.SpecialFolder.MyVideos),
            profile == "" ? "" : Path.Combine(profile, "Downloads") })
            Add(blockSelf, s);
    }

    static string Sf(Environment.SpecialFolder f) { try { return Environment.GetFolderPath(f); } catch { return ""; } }
    static void Add(List<string> l, string p) { if (!string.IsNullOrEmpty(p)) l.Add(p.TrimEnd('\\')); }
    static bool Eq(string a, string b) { return string.Equals(a, b, StringComparison.OrdinalIgnoreCase); }
    static bool Inside(string p, string dir) { return p.Length > dir.Length && p[dir.Length] == '\\' && p.StartsWith(dir, StringComparison.OrdinalIgnoreCase); }

    public static int Check(string path, bool isDir, out string why)
    {
        string p = path.TrimEnd('\\');
        foreach (var b in blockTree)
            if (Eq(p, b) || Inside(p, b)) { why = "it is part of Windows. To free space there, use Disk Cleanup > \"Clean up system files\"."; return Block; }
        string parent = Path.GetDirectoryName(p), root = Path.GetPathRoot(p);
        if (parent != null && Eq(parent.TrimEnd('\\'), root.TrimEnd('\\')))
            foreach (var n in driveTop)
                if (Eq(Path.GetFileName(p), n)) { why = "Windows needs it to start up or run (page file, recovery, restore points...)."; return Block; }
        foreach (var b in blockSelf)
            if (Eq(p, b)) { why = "Windows and your apps need this folder itself. Delete things inside it instead."; return Block; }
        if (isDir)
        {
            foreach (var b in blockTree) if (Inside(b, p)) { why = "it contains " + b + "."; return Block; }
            foreach (var b in blockSelf) if (Inside(b, p)) { why = "it contains " + b + "."; return Block; }
        }
        if (Eq(p, temp) || Inside(p, temp)) { why = null; return Ok; } // temp files are fair game
        foreach (var w in warnTree)
            if (Inside(p, w)) { why = "it belongs to an installed app or its settings, so the app may stop working. The safe way is Settings > Apps > Uninstall."; return Warn; }
        try
        {
            if (!isDir && (File.GetAttributes(p) & FileAttributes.System) != 0) { why = "Windows marks it as a system file."; return Warn; }
        }
        catch { }
        why = null;
        return Ok;
    }

    public static int Check(object it) { string why; return Check(Item.PathOf(it), it is DirNode, out why); }

    // Shows what is refused and asks about risky items. Returns what may go ahead, or null to stop.
    public static List<object> Confirm(IWin32Window owner, List<object> items)
    {
        var blocked = new List<string>();
        var warned = new List<string>();
        var ok = new List<object>();
        foreach (var it in items)
        {
            string why;
            int level = Check(Item.PathOf(it), it is DirNode, out why);
            string line = Item.PathOf(it) + "\n        " + why;
            if (level == Block) { blocked.Add(line); continue; }
            if (level == Warn) warned.Add(line);
            ok.Add(it);
        }
        if (blocked.Count > 0)
            MessageBox.Show(owner, "Folder Sizes won't delete " + (blocked.Count == 1 ? "this" : "these " + blocked.Count + " items") + " because\n\n" + Lines(blocked)
                + (ok.Count > 0 ? "\n\nThe other selected items can still be deleted." : ""), "Protected", MessageBoxButtons.OK, MessageBoxIcon.Stop);
        if (ok.Count == 0) return null;
        if (warned.Count > 0 && MessageBox.Show(owner, "Careful, deleting " + (warned.Count == 1 ? "this" : "these " + warned.Count + " items") + " can break things:\n\n"
                + Lines(warned) + "\n\nDelete anyway?", "Important files", MessageBoxButtons.YesNo, MessageBoxIcon.Warning, MessageBoxDefaultButton.Button2) != DialogResult.Yes)
            return null;
        return ok;
    }

    static string Lines(List<string> l)
    {
        int shown = Math.Min(l.Count, 6);
        string s = string.Join("\n\n", l.GetRange(0, shown).ToArray());
        return l.Count > shown ? s + "\n\n...and " + (l.Count - shown) + " more" : s;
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

    // Same size -> same start, middle and end 64 KB -> same full MD5. Hard links are skipped: deleting one frees nothing.
    // Opening a file is the slow part, not reading it (the antivirus checks every open: 218 s for 16k small files,
    // 60 MB read), so many files are hashed at once. Whole-file reads use fewer threads so a hard disk doesn't thrash.
    public static List<List<FileEntry>> Find(DirNode root, long minSize)
    {
        Checked = 0; Read = 0;
        var bySize = new Dictionary<long, List<FileEntry>>();
        Collect(root, Math.Max(minSize, 1), bySize);
        var cands = new List<FileEntry>();
        foreach (var g in bySize.Values) if (g.Count > 1) cands.AddRange(g);
        var result = new List<List<FileEntry>>();
        var bigFiles = new List<FileEntry>();
        foreach (var a in Group(cands, HashAll(cands, PartHash, 16)))
        {
            if (a[0].Size <= 3 * Part) result.Add(a); // the part hash already covered the whole file
            else bigFiles.AddRange(a);
        }
        result.AddRange(Group(bigFiles, HashAll(bigFiles, FullHash, 4)));
        result.Sort((x, y) => Wasted(y).CompareTo(Wasted(x)));
        return result;
    }

    static string[] HashAll(List<FileEntry> files, Func<FileEntry, string> hash, int threads)
    {
        var r = new string[files.Count];
        Parallel.For(0, files.Count, new ParallelOptions { MaxDegreeOfParallelism = threads }, i => { if (!Cancel) r[i] = hash(files[i]); });
        return r;
    }

    static List<List<FileEntry>> Group(List<FileEntry> files, string[] hashes)
    {
        var d = new Dictionary<string, List<FileEntry>>();
        for (int i = 0; i < files.Count; i++)
        {
            if (hashes[i] == null) continue;
            string key = files[i].Size + ":" + hashes[i];
            List<FileEntry> l;
            if (!d.TryGetValue(key, out l)) d[key] = l = new List<FileEntry>();
            l.Add(files[i]);
        }
        var r = new List<List<FileEntry>>();
        foreach (var l in d.Values) if (l.Count > 1) r.Add(l);
        return r;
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
                int len = (int)Math.Min(f.Size, 3 * Part);
                var buf = new byte[len];
                if (f.Size <= 3 * Part) { if (!ReadFull(s, buf, 0, len)) return null; }
                else
                {
                    // Start, middle and end: same-size videos and disk images often share headers and footers.
                    if (!ReadFull(s, buf, 0, Part)) return null;
                    s.Seek(f.Size / 2 - Part / 2, SeekOrigin.Begin);
                    if (!ReadFull(s, buf, Part, Part)) return null;
                    s.Seek(-Part, SeekOrigin.End);
                    if (!ReadFull(s, buf, 2 * Part, Part)) return null;
                }
                Interlocked.Increment(ref Checked); Interlocked.Add(ref Read, len);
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
                    Interlocked.Add(ref Read, n);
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

    // One level only: each box is one item of the current folder. The old nested boxes inside boxes were hard to read.
    class Tile { public RectangleF R; public object Item; public long Size; public int Count; }
    const int MaxTiles = 60;
    DirNode root;
    List<Tile> tiles = new List<Tile>();
    Tile hover;
    HashSet<object> sel = new HashSet<object>();
    int InfoH { get { return UI.S(52); } }

    public TreemapView() { DoubleBuffered = true; TabStop = true; }

    public List<object> Selection { get { return new List<object>(sel); } }
    public void SelectAll() { sel.Clear(); foreach (var t in tiles) if (t.Item != null) sel.Add(t.Item); Invalidate(); }
    public void ClearSelection() { sel.Clear(); Invalidate(); }

    public void SetRoot(DirNode r)
    {
        if (r != root) sel.Clear();
        root = r;
        sel.RemoveWhere(Model.Gone);
        Rebuild();
    }

    protected override void OnSizeChanged(EventArgs e) { base.OnSizeChanged(e); if (Visible && root != null) Rebuild(); }

    void Rebuild()
    {
        tiles.Clear(); hover = null;
        int w = Width, h = Height - InfoH;
        if (root != null && root.Size > 0 && w > 40 && h > 40)
        {
            var items = Item.Children(root);
            // The biggest items get a box each; the long tail of tiny ones becomes one "smaller items" box.
            int shown = 0;
            long min = root.Size / 300;
            while (shown < items.Count && shown < MaxTiles && Item.Size(items[shown]) >= min) shown++;
            if (items.Count - shown == 1) shown++;
            var list = new List<Tile>();
            for (int i = 0; i < shown; i++) list.Add(new Tile { Item = items[i], Size = Item.Size(items[i]) });
            if (shown < items.Count)
            {
                var rest = new Tile { Count = items.Count - shown };
                for (int i = shown; i < items.Count; i++) rest.Size += Item.Size(items[i]);
                list.Add(rest);
                list.Sort((a, b) => b.Size.CompareTo(a.Size)); // the layout wants biggest first
            }
            var sizes = new long[list.Count];
            for (int i = 0; i < sizes.Length; i++) sizes[i] = Math.Max(1, list[i].Size);
            var rects = Squarify.Layout(sizes, new RectangleF(0, 0, w, h));
            float gap = UI.S(4);
            for (int i = 0; i < list.Count; i++)
            {
                var rc = rects[i];
                var t = list[i];
                t.R = new RectangleF(rc.X + gap / 2, rc.Y + gap / 2, rc.Width - gap, rc.Height - gap);
                if (t.R.Width >= 1 && t.R.Height >= 1) tiles.Add(t);
            }
        }
        Invalidate();
    }

    void DrawTile(Graphics g, Tile t)
    {
        var r = Rectangle.Round(t.R);
        var d = t.Item as DirNode;
        Color c = t.Item == null ? UI.Track : UI.ColorOf(t.Item);
        using (var b = new SolidBrush(c)) g.FillRectangle(b, r);
        if (d != null) // a darker strip on top, like a folder tab, tells folders from files
            using (var b = new SolidBrush(UI.Mix(c, Color.Black, 0.3f))) g.FillRectangle(b, r.X, r.Y, r.Width, Math.Min(r.Height, UI.S(6)));
        var ink = t.Item == null ? UI.Ink : UI.TextOn(c);
        bool big = r.Width > UI.S(300) && r.Height > UI.S(130);
        var nameFont = big ? UI.Title : UI.Bold;
        int pad = UI.S(big ? 12 : 7), lh = nameFont.Height, lh2 = UI.Font.Height;
        if (r.Width < UI.S(40) || r.Height < lh + UI.S(6)) return;
        var flags = TextFormatFlags.EndEllipsis | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding;
        string name = t.Item == null ? UI.N(t.Count) + " smaller items" : Item.Name(t.Item);
        int y = r.Y + Math.Min(pad, (r.Height - lh) / 2);
        TextRenderer.DrawText(g, name, nameFont, new Rectangle(r.X + pad, y, r.Width - 2 * pad, lh), ink, flags);
        if (r.Height < (y - r.Y) + lh + lh2) return;
        string info = UI.Fmt(t.Size) + "  ·  " + UI.Pct(t.Size, root.Size) + (d != null ? "  ·  folder" : "");
        TextRenderer.DrawText(g, info, UI.Font, new Rectangle(r.X + pad, y + lh, r.Width - 2 * pad, lh2), ink, flags);
    }

    static void Outline(Graphics g, RectangleF r, float w)
    {
        using (var p = new Pen(UI.Dark ? Color.White : Color.Black, w)) g.DrawRectangle(p, r.X + w / 2, r.Y + w / 2, r.Width - w, r.Height - w);
        using (var p = new Pen(UI.Dark ? Color.Black : Color.White)) g.DrawRectangle(p, r.X + w, r.Y + w, r.Width - 2 * w - 1, r.Height - 2 * w - 1);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        g.Clear(UI.Back);
        // Drawn straight to the screen each time (at most 61 boxes): text drawn into an off-screen bitmap got dark fringes.
        foreach (var t in tiles) DrawTile(g, t);
        foreach (var t in tiles) if (t.Item != null && sel.Contains(t.Item)) Outline(g, t.R, UI.S(4));
        if (hover != null && hover.Item != null && !sel.Contains(hover.Item)) Outline(g, hover.R, UI.S(2));
        if (root == null) return;

        string text;
        if (hover != null && hover.Item == null)
            text = UI.N(hover.Count) + " smaller items, " + UI.Fmt(hover.Size) + " together. The List view shows them one by one.";
        else if (hover != null)
            text = Item.PathOf(hover.Item) + "     " + UI.Fmt(hover.Size) + "  (" + UI.Pct(hover.Size, root.Size) + ")     " + UI.CatText(hover.Item);
        else if (sel.Count > 0)
        {
            long s = 0;
            foreach (var o in sel) s += Item.Size(o);
            text = UI.N(sel.Count) + " selected, " + UI.Fmt(s) + ".    Delete: Recycle Bin    Enter: open    Esc: clear";
        }
        else text = "Each box is one item in this folder: bigger box = more space. Double-click a folder to go in, Backspace to go back.";
        int half = InfoH / 2, x = UI.S(6);
        TextRenderer.DrawText(g, text, UI.Font, new Rectangle(x, Height - InfoH, Width - UI.S(12), half), UI.Ink,
            TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis);

        // Colour key in one row: what each colour means, biggest first.
        var order = new List<int>();
        for (int i = 0; i < Cats.Count; i++) if (root.CatSize[i] > 0) order.Add(i);
        order.Sort((a, b) => root.CatSize[b].CompareTo(root.CatSize[a]));
        int y = Height - half, sq = UI.S(11);
        foreach (int c in order)
        {
            using (var b = new SolidBrush(Cats.Colors[c])) g.FillRectangle(b, x, y + (half - sq) / 2, sq, sq);
            string label = Cats.Names[c];
            int tw = TextRenderer.MeasureText(label, UI.Small, Size.Empty, TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding).Width;
            TextRenderer.DrawText(g, label, UI.Small, new Rectangle(x + sq + UI.S(5), y, tw + UI.S(4), half), UI.Muted,
                TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding);
            x += sq + UI.S(5) + tw + UI.S(18);
        }
    }

    Tile Hit(Point p)
    {
        foreach (var t in tiles) if (t.R.Contains(p.X, p.Y)) return t;
        return null;
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        var h = Hit(e.Location);
        if (h != hover) { hover = h; Invalidate(); }
        Cursor = h != null && h.Item != null ? Cursors.Hand : Cursors.Default;
        base.OnMouseMove(e);
    }

    protected override void OnMouseLeave(EventArgs e) { hover = null; Invalidate(); base.OnMouseLeave(e); }

    protected override void OnMouseDown(MouseEventArgs e) { Focus(); base.OnMouseDown(e); }

    protected override void OnMouseClick(MouseEventArgs e)
    {
        var h = Hit(e.Location);
        object it = h != null ? h.Item : null;
        if (e.Button == MouseButtons.Left)
        {
            if (it == null) { ClearSelection(); return; }
            if ((ModifierKeys & (Keys.Control | Keys.Shift)) != 0) { if (!sel.Remove(it)) sel.Add(it); Invalidate(); return; }
            sel.Clear(); sel.Add(it); Invalidate();
            if (Picked != null) Picked(it);
        }
        if (e.Button == MouseButtons.Right && it != null)
        {
            if (!sel.Contains(it)) { sel.Clear(); sel.Add(it); Invalidate(); }
            if (Menu != null) Menu(it, e.Location);
        }
    }

    protected override void OnMouseDoubleClick(MouseEventArgs e)
    {
        var h = Hit(e.Location);
        if (h != null && h.Item != null && e.Button == MouseButtons.Left && Opened != null) Opened(h.Item);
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
    ToolStripComboBox minBox = new ToolStripComboBox(), sortBox = new ToolStripComboBox();
    Label info = new Label { Dock = DockStyle.Top, TextAlign = ContentAlignment.MiddleLeft, AutoEllipsis = true }; // own line: in the bar it pushed the buttons off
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
        sortBox.DropDownStyle = ComboBoxStyle.DropDownList;
        sortBox.Items.AddRange(new object[] { "Best to delete first", "Most space freed", "Biggest files", "Most copies", "Name (A to Z)", "Newest first" });
        sortBox.SelectedIndex = 0;
        sortBox.ToolTipText = "Best to delete first: the most space you can free without touching app or Windows folders";
        sortBox.SelectedIndexChanged += delegate { if (groups != null) Reload(); };
        bFind.Font = UI.Bold;
        bFind.Click += delegate { Find(); };
        bStop.Visible = false;
        bStop.Click += delegate { Dupes.Cancel = true; };
        bMark.ToolTipText = "Checks every copy except the oldest one in each set";
        bMark.Click += delegate { MarkExtras(); };
        bDelete.Click += delegate { DeleteChecked(); };
        bar.Items.AddRange(new ToolStripItem[] { bFind, minBox, bStop, new ToolStripSeparator(), new ToolStripLabel("Sort") { Tag = "muted" }, sortBox, new ToolStripSeparator(), bMark, bDelete });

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
        Controls.Add(info);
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
        sortBox.Font = UI.Font;
        sortBox.ComboBox.BackColor = UI.Panel;
        sortBox.ComboBox.ForeColor = UI.Ink;
        sortBox.FlatStyle = FlatStyle.Flat;
        sortBox.Size = new Size(UI.S(170), sortBox.Height);
        info.Font = UI.Font; info.ForeColor = UI.Muted; info.BackColor = UI.Back;
        info.Height = UI.S(30); info.Padding = new Padding(UI.S(10), 0, UI.S(10), 0);
        Look.List(list, ratio);
    }

    public void ShowFor(DirNode d)
    {
        bFind.Text = "Find duplicates here"; // the full path made the bar too wide and pushed its buttons off
        bFind.ToolTipText = "Compare the files inside " + d.FullPath;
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
        SortGroups();
        bulk = true;
        list.BeginUpdate();
        list.Items.Clear(); list.Groups.Clear();
        long wasted = 0;
        int shown = 0;
        foreach (var g in groups)
        {
            wasted += Dupes.Wasted(g);
            if (shown++ >= 1000) continue;
            var lg = new ListViewGroup(g.Count + " copies   ·   " + UI.Fmt(g[0].Size) + " each   ·   " + UI.Fmt(Dupes.Wasted(g)) + " extra   ·   " + g[0].Name
                + (safe[g] < g.Count ? "   ·   in app or Windows folders, careful" : ""));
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
              (groups.Count > 1000 ? " (showing the first 1 000)" : "");
        UpdateChecked();
    }

    // Safe = can go without a warning (not in Windows, Program Files, AppData...). Checked once per Reload.
    Dictionary<List<FileEntry>, int> safe = new Dictionary<List<FileEntry>, int>();

    long SafeToFree(List<FileEntry> g) { return Math.Min(safe[g], g.Count - 1) * g[0].Size; }

    void SortGroups()
    {
        safe.Clear();
        foreach (var g in groups)
        {
            int n = 0;
            var level = new Dictionary<FileEntry, int>();
            foreach (var f in g) { level[f] = Safety.Check(f); if (level[f] == Safety.Ok) n++; }
            safe[g] = n;
            // Inside a set: protected copies first (they stay), then oldest first (the one "Check extra copies" keeps).
            g.Sort((a, b) => level[a] != level[b] ? level[b].CompareTo(level[a]) : a.Time.CompareTo(b.Time));
        }
        Comparison<List<FileEntry>> by;
        switch (sortBox.SelectedIndex)
        {
            case 1: by = (x, y) => Dupes.Wasted(y).CompareTo(Dupes.Wasted(x)); break;
            case 2: by = (x, y) => y[0].Size.CompareTo(x[0].Size); break;
            case 3: by = (x, y) => y.Count != x.Count ? y.Count.CompareTo(x.Count) : Dupes.Wasted(y).CompareTo(Dupes.Wasted(x)); break;
            case 4: by = (x, y) => string.Compare(x[0].Name, y[0].Name, StringComparison.CurrentCultureIgnoreCase); break;
            case 5: by = (x, y) => Newest(y).CompareTo(Newest(x)); break;
            default: by = (x, y) => SafeToFree(y) != SafeToFree(x) ? SafeToFree(y).CompareTo(SafeToFree(x)) : Dupes.Wasted(y).CompareTo(Dupes.Wasted(x)); break;
        }
        groups.Sort(by);
    }

    static long Newest(List<FileEntry> g) { long t = 0; foreach (var f in g) if (f.Time > t) t = f.Time; return t; }

    void MarkExtras()
    {
        bulk = true;
        foreach (ListViewGroup lg in list.Groups)
        {
            ListViewItem keep = null;
            foreach (ListViewItem li in lg.Items)
                if (keep == null || ((FileEntry)li.Tag).Time < ((FileEntry)keep.Tag).Time) keep = li;
            // Copies inside Windows, Program Files or AppData are never ticked automatically: apps load them from there.
            foreach (ListViewItem li in lg.Items) li.Checked = li != keep && Safety.Check(li.Tag) == Safety.Ok;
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

    public bool HasChecked { get { return list.CheckedItems.Count > 0; } }

    public void DeleteChecked()
    {
        var sel = new List<FileEntry>();
        long size = 0;
        foreach (ListViewItem li in list.CheckedItems) sel.Add((FileEntry)li.Tag);
        if (sel.Count == 0) return;
        var allowed = Safety.Confirm(this, sel.ConvertAll(f => (object)f));
        if (allowed == null) return;
        sel = allowed.ConvertAll(o => (FileEntry)o);
        foreach (var f in sel) size += f.Size;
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

    Stack<DirNode> backStack = new Stack<DirNode>(), fwdStack = new Stack<DirNode>();
    DirNode shownDir;
    bool historyMove;

    DirNode CurrentDir { get { return tree.SelectedNode != null ? (DirNode)tree.SelectedNode.Tag : null; } }

    ToolStripItem[] displayItems;
    // List view sort choices: (column, biggest/newest first). Column clicks pick the matching choice too.
    static readonly string[] SortNames = { "Biggest first", "Smallest first", "Name (A to Z)", "Newest first", "Oldest first", "Type", "Most files inside" };
    static readonly int[] SortCol = { 1, 1, 0, 4, 4, 5, 3 };
    static readonly bool[] SortDesc = { true, false, false, true, false, false, true };
    ToolStripComboBox sortBox = new ToolStripComboBox();
    ToolStripLabel sortLabel;
    ToolStrip listBar = new ToolStrip();
    Panel listPanel = new Panel();
    bool sortSync;

    static ToolStripLabel GroupLabel(string text) { return new ToolStripLabel(text) { Tag = "group" }; }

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
        var back = new ToolStripButton("←") { ToolTipText = "Back (Alt+Left, or the mouse's back button)" };
        back.Click += delegate { GoHistory(false); };
        var forward = new ToolStripButton("→") { ToolTipText = "Forward (Alt+Right)" };
        forward.Click += delegate { GoHistory(true); };
        var up = new ToolStripButton("↑  Up") { ToolTipText = "Go to the parent folder (Backspace)" };
        up.Click += delegate { GoUp(); };
        var rescan = new ToolStripButton("⟳  Rescan") { ToolTipText = "Scan again (F5)" };
        rescan.Click += delegate { StartScan(); };
        bar.Items.Add(back);
        bar.Items.Add(forward);
        bar.Items.Add(up);
        bar.Items.Add(rescan);
        bar.Items.Add(new ToolStripSeparator());
        bar.Items.Add(GroupLabel("View"));
        for (int i = 0; i < ViewNames.Length; i++)
        {
            int v = i;
            viewButtons[i] = new ToolStripButton(ViewNames[i]) { ToolTipText = ViewNames[i] + " (Ctrl+" + (i + 1) + ")" };
            viewButtons[i].Click += delegate { SetView(v); };
            bar.Items.Add(viewButtons[i]);
        }
        sortLabel = GroupLabel("Sort");
        sortBox.DropDownStyle = ComboBoxStyle.DropDownList;
        sortBox.Items.AddRange(SortNames);
        sortBox.ToolTipText = "How the List view is ordered (clicking a column header works too)";
        for (int i = 0; i < SortNames.Length; i++) if (SortCol[i] == sorter.Col && SortDesc[i] == sorter.Desc) sortBox.SelectedIndex = i;
        sortBox.SelectedIndexChanged += delegate
        {
            if (sortSync || sortBox.SelectedIndex < 0) return;
            sorter.Col = SortCol[sortBox.SelectedIndex]; sorter.Desc = SortDesc[sortBox.SelectedIndex];
            list.Sort();
            SaveSettings();
        };
        // The sort choice sits on the List itself, so the main toolbar stays the same in every view.
        listBar.GripStyle = ToolStripGripStyle.Hidden;
        listBar.Dock = DockStyle.Top;
        listBar.Items.Add(sortLabel);
        listBar.Items.Add(sortBox);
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
        var temp = new ToolStripButton("Clean temp files...") { ToolTipText = "Delete leftover temporary files (only ones older than a day and not in use)" };
        temp.Click += delegate { CleanTemp(); };
        bar.Items.Add(GroupLabel("Tools"));
        bar.Items.Add(copyToggle);
        bar.Items.Add(explorer);
        bar.Items.Add(temp);
        bar.Items.Add(adminBtn);
        zoomOut.ToolTipText = "Smaller (Ctrl + minus, or Ctrl + mouse wheel)";
        zoomIn.ToolTipText = "Bigger (Ctrl + plus, or Ctrl + mouse wheel)";
        zoomLbl.ToolTipText = "Zoom. Ctrl + 0 resets it.";
        zoomOut.Click += delegate { ZoomTo(UI.Zoom - 0.1f); };
        zoomIn.Click += delegate { ZoomTo(UI.Zoom + 0.1f); };
        darkBtn.ToolTipText = "Switch between dark and light";
        darkBtn.Click += delegate { darkSetting = UI.Dark ? 0 : 1; UI.SetDark(darkSetting == 1); ApplyLook(1f); SaveSettings(); };
        var help = new ToolStripButton("?  Shortcuts") { ToolTipText = "Keyboard shortcuts (F1)" };
        help.Click += delegate { ShowShortcuts(); };
        // Text size, dark mode and help sit at the bottom right (like Word's zoom), so the toolbar fits at big zoom.
        displayItems = new ToolStripItem[] { new ToolStripSeparator(), zoomOut, zoomLbl, zoomIn, new ToolStripSeparator(), darkBtn, new ToolStripSeparator(), help };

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
        tree.AfterSelect += delegate
        {
            var d = CurrentDir;
            if (!historyMove && shownDir != null && d != shownDir) { backStack.Push(shownDir); fwdStack.Clear(); }
            shownDir = d;
            lastPicked = null;
            ShowCurrent();
        };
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
            sortSync = true;
            sortBox.SelectedIndex = -1;
            for (int i = 0; i < SortNames.Length; i++) if (SortCol[i] == sorter.Col && SortDesc[i] == sorter.Desc) sortBox.SelectedIndex = i;
            sortSync = false;
            SaveSettings();
        };
        list.MouseClick += (s, e) =>
        {
            var it = list.GetItemAt(e.X, e.Y);
            if (it == null) return;
            // Ctrl/Shift+click builds a selection like in File Explorer, so it doesn't also copy a path.
            if (e.Button == MouseButtons.Left) { if ((ModifierKeys & (Keys.Control | Keys.Shift)) == 0) Pick(it.Tag); else lastPicked = it.Tag; }
            if (e.Button == MouseButtons.Right) ShowMenu(it.Tag, list, e.Location);
        };
        list.SelectedIndexChanged += delegate
        {
            if (list.SelectedItems.Count < 2) return;
            long size = 0;
            foreach (ListViewItem li in list.SelectedItems) size += Item.Size(li.Tag);
            status.Text = UI.N(list.SelectedItems.Count) + " selected, " + UI.Fmt(size) + "    (Delete moves them to the Recycle Bin)";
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
        listPanel.Controls.Add(list);
        listPanel.Controls.Add(listBar);
        views = new Control[] { summary, listPanel, circle, blocks, dups };

        split = new SplitContainer { Dock = DockStyle.Fill, FixedPanel = FixedPanel.Panel1, SplitterWidth = UI.S(5) };
        split.Panel1.Controls.Add(tree);
        foreach (var v in views) { v.Dock = DockStyle.Fill; v.Visible = false; split.Panel2.Controls.Add(v); }

        status.Spring = true;
        status.TextAlign = ContentAlignment.MiddleLeft;
        progress.Style = ProgressBarStyle.Marquee;
        progress.Visible = false;
        strip.Items.Add(status);
        strip.Items.Add(progress);
        strip.Items.AddRange(displayItems);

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
                int sort = Math.Max(0, Math.Min(SortNames.Length - 1, (int)k.GetValue("Sort", 0)));
                sorter.Col = SortCol[sort]; sorter.Desc = SortDesc[sort];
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
                k.SetValue("Sort", Math.Max(0, sortBox.SelectedIndex));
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
        Look.Strip(bar); Look.Strip(strip); Look.Strip(menu); Look.Strip(listBar);
        listBar.Padding = new Padding(UI.S(8), UI.S(2), UI.S(8), UI.S(2));
        sortLabel.ForeColor = UI.Muted;
        bar.Padding = new Padding(UI.S(4));
        // Wide gaps and small grey labels split the toolbar into groups that do different things.
        foreach (ToolStripItem it in bar.Items)
        {
            if (it is ToolStripSeparator) it.Margin = new Padding(UI.S(14), UI.S(3), UI.S(14), UI.S(3));
            if ("group".Equals(it.Tag)) { it.ForeColor = UI.Muted; it.Font = UI.Small; it.Margin = new Padding(0, 0, UI.S(4), 0); }
        }
        foreach (ToolStripItem it in strip.Items) if (it is ToolStripSeparator) it.Margin = new Padding(UI.S(8), UI.S(2), UI.S(8), UI.S(2));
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
        sortBox.Font = UI.Font; sortBox.ComboBox.BackColor = UI.Panel; sortBox.ComboBox.ForeColor = UI.Ink;
        sortBox.FlatStyle = FlatStyle.Flat; sortBox.Size = new Size(UI.S(150), sortBox.Height);
        darkBtn.Text = UI.Dark ? "Light mode" : "Dark mode"; // says what a click does; a "checked" look was unreadable in the status bar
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
        if (Form.ActiveForm != this) return false;
        if (m.Msg == 0x020C) // WM_XBUTTONUP: the mouse's side buttons go back and forward, as in File Explorer
        {
            GoHistory(((m.WParam.ToInt64() >> 16) & 0xFFFF) == 2);
            return true;
        }
        // Ctrl + mouse wheel anywhere in this window zooms
        if (m.Msg != 0x020A || (Control.ModifierKeys & Keys.Control) == 0) return false;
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
        backStack.Clear(); fwdStack.Clear(); shownDir = null;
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

    void GoHistory(bool forward)
    {
        var from = forward ? fwdStack : backStack;
        var to = forward ? backStack : fwdStack;
        while (from.Count > 0 && Model.Gone(from.Peek())) from.Pop(); // skip folders deleted since
        if (from.Count == 0 || CurrentDir == null) return;
        to.Push(CurrentDir);
        historyMove = true;
        try { SelectDir(from.Pop()); }
        finally { historyMove = false; }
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
        // Right-clicking one of several selected items acts on all of them, as in File Explorer.
        var targets = c == list || c == blocks ? Selected() : new List<object>();
        if (!targets.Contains(it)) targets = new List<object> { it };
        if (d == null)
            AddMenu("Open", "Enter", delegate { try { Process.Start(Item.PathOf(it)); } catch (Exception ex) { status.Text = ex.Message; } });
        AddMenu(d != null ? "Open in File Explorer" : "Show in File Explorer", null, delegate { ShowInExplorer(it); });
        if (d != null && d != CurrentDir) AddMenu("Look inside", "Enter", delegate { SelectDir(d); });
        AddMenu(targets.Count > 1 ? "Copy " + targets.Count + " paths" : "Copy path", "Ctrl+C", delegate { CopyPaths(targets); });
        menu.Items.Add(new ToolStripSeparator());
        bool canDelete = d == null || d.Parent != null;
        string n = targets.Count > 1 ? " " + targets.Count + " items" : "";
        AddMenu("Delete" + n + " (to Recycle Bin)...", "Del", delegate { DeleteItems(targets, false); }).Enabled = canDelete;
        AddMenu("Delete" + n + " permanently...", "Shift+Del", delegate { DeleteItems(targets, true); }).Enabled = canDelete;
        menu.Show(c, p);
    }

    ToolStripMenuItem AddMenu(string text, string keys, EventHandler click)
    {
        var mi = new ToolStripMenuItem(text, null, click) { ShortcutKeyDisplayString = keys };
        menu.Items.Add(mi);
        return mi;
    }

    // What Delete, Ctrl+C and Enter act on: the selection in the view in front, like in File Explorer.
    List<object> Selected()
    {
        var r = new List<object>();
        if (tree.Focused) { if (CurrentDir != null) r.Add(CurrentDir); return r; }
        if (view == 1) foreach (ListViewItem li in list.SelectedItems) r.Add(li.Tag);
        else if (view == 3) r = blocks.Selection;
        if (r.Count == 0 && lastPicked != null && !Model.Gone(lastPicked)) r.Add(lastPicked);
        return r;
    }

    void CopyPaths(List<object> items)
    {
        if (items.Count == 0) return;
        var paths = new List<string>();
        foreach (var o in items) paths.Add(Item.PathOf(o));
        Copy(string.Join("\r\n", paths.ToArray()));
        if (items.Count > 1) status.Text = "Copied " + items.Count + " paths";
    }

    void DeleteItems(List<object> items, bool permanent)
    {
        items = items.FindAll(o => !(o is DirNode && ((DirNode)o).Parent == null)); // never the scanned folder itself
        if (items.Count == 0) return;
        items = Safety.Confirm(this, items);
        if (items == null) return;
        long size = 0;
        foreach (var o in items) size += Item.Size(o);
        string what = items.Count > 1 ? UI.N(items.Count) + " items"
            : items[0] is DirNode ? "the folder \"" + Item.Name(items[0]) + "\" and everything in it" : "\"" + Item.Name(items[0]) + "\"";
        string msg = permanent
            ? "Permanently delete " + what + " (" + UI.Fmt(size) + ")?\n\nThis skips the Recycle Bin. It cannot be undone."
            : "Move " + what + " (" + UI.Fmt(size) + ") to the Recycle Bin?";
        if (MessageBox.Show(this, msg, permanent ? "Delete permanently" : "Delete", MessageBoxButtons.YesNo,
                permanent ? MessageBoxIcon.Warning : MessageBoxIcon.Question) != DialogResult.Yes) return;
        Cursor = Cursors.WaitCursor;
        int failed = 0;
        foreach (var o in items) if (!Model.Gone(o) && !Model.Delete(o, permanent)) failed++;
        Cursor = Cursors.Default;
        lastPicked = null;
        AfterDelete();
        dups.Reload();
        string done = items.Count == 1 ? Item.PathOf(items[0]) : UI.N(items.Count - failed) + " items (" + UI.Fmt(size) + ")";
        status.Text = failed == items.Count ? "Could not delete " + done
            : (permanent ? "Deleted: " : "Moved to the Recycle Bin: ") + done + (failed > 0 && items.Count > 1 ? ", " + failed + " could not be deleted" : "");
    }

    void CleanTemp()
    {
        status.Text = "Looking for old temp files...";
        Cursor = Cursors.WaitCursor;
        var scan = TempClean.Find(TempClean.Folders());
        Cursor = Cursors.Default;
        if (scan.Files.Count == 0)
        {
            status.Text = "No temp files older than a day were found.";
            MessageBox.Show(this, "There are no temp files older than a day to delete." + (scan.Denied ? "\n\n" + TempClean.AdminNote : ""), "Clean temp files");
            return;
        }
        string msg = "Found " + UI.N(scan.Files.Count) + " temp files (" + UI.Fmt(scan.Bytes) + ") that nothing has changed for over a day, in:\n\n    "
            + string.Join("\n    ", scan.Roots.ToArray())
            + "\n\nThey will be deleted for good (not to the Recycle Bin), the same as Windows' own Disk Cleanup does."
            + "\nFiles that a program is using right now, or that are read-only, are left alone."
            + (scan.Denied ? "\n\n" + TempClean.AdminNote : "")
            + "\n\nDelete them?";
        if (MessageBox.Show(this, msg, "Clean temp files", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) { status.Text = ""; return; }
        Cursor = Cursors.WaitCursor;
        int skipped;
        long freed = TempClean.Delete(scan, out skipped);
        Cursor = Cursors.Default;
        status.Text = "Freed " + UI.Fmt(freed) + " of temp files" + (skipped > 0 ? ", " + UI.N(skipped) + " in use or read-only were left alone" : "");
        // The scan no longer matches the disk if it covered a temp folder: scan again so the numbers stay true.
        foreach (var r in scan.Roots)
            if (r.StartsWith(rootPath.TrimEnd('\\') + "\\", StringComparison.OrdinalIgnoreCase) || rootPath.StartsWith(r, StringComparison.OrdinalIgnoreCase)) { StartScan(); break; }
    }

    void ShowShortcuts()
    {
        MessageBox.Show(this,
            "Enter\t\tOpen / look inside\n" +
            "Backspace, Alt+Up\tUp one folder\n" +
            "Alt+Left / Alt+Right\tBack / forward (or the mouse's side buttons)\n" +
            "Delete\t\tMove to the Recycle Bin\n" +
            "Shift+Delete\tDelete permanently\n" +
            "Ctrl+click, Shift+click\tSelect several (List and Blocks)\n" +
            "Ctrl+A\t\tSelect all (List and Blocks)\n" +
            "Esc\t\tClear the selection (Blocks)\n" +
            "Ctrl+C\t\tCopy the path(s)\n" +
            "F5\t\tScan again\n" +
            "Ctrl+1 ... Ctrl+5\tSwitch view\n" +
            "Ctrl + plus / minus / 0\tBigger / smaller / normal text (also Ctrl + mouse wheel)\n" +
            "Typing a name\tJumps to it (List and folder tree)",
            "Keyboard shortcuts");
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
        if (keyData == (Keys.Alt | Keys.Left)) { GoHistory(false); return true; }
        if (keyData == (Keys.Alt | Keys.Right)) { GoHistory(true); return true; }
        if (keyData == Keys.F1) { ShowShortcuts(); return true; }
        if (keyData == (Keys.Control | Keys.C)) { CopyPaths(Selected()); return true; }
        if (keyData == Keys.Delete || keyData == (Keys.Shift | Keys.Delete))
        {
            // In Duplicates, Delete takes the checked copies, like its "Delete checked" button.
            if (view == 4 && !tree.Focused && keyData == Keys.Delete && dups.HasChecked) dups.DeleteChecked();
            else DeleteItems(Selected(), keyData != Keys.Delete);
            return true;
        }
        if (keyData == (Keys.Control | Keys.A) && view == 1)
        {
            list.BeginUpdate();
            foreach (ListViewItem li in list.Items) li.Selected = true;
            list.EndUpdate();
            list.Focus();
            return true;
        }
        if (keyData == (Keys.Control | Keys.A) && view == 3) { blocks.SelectAll(); return true; }
        if (keyData == Keys.Escape && view == 3) { blocks.ClearSelection(); return true; }
        if (keyData == Keys.Enter && view == 3) { var s = blocks.Selection; if (s.Count > 0) Open(s[0]); return true; }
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
            mid[100000] ^= 1; // between the start, middle and end samples, so only the full hash can tell it apart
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

            // Temp cleanup on a stand-in temp folder: only old, writable, unused files go.
            var tmp = Path.Combine(dir, "tmp");
            var oldDir = Path.Combine(tmp, "olddir");
            Directory.CreateDirectory(oldDir);
            var old = DateTime.UtcNow.AddDays(-3);
            string[] names = { "old.tmp", "new.tmp", "readonly.tmp", "inuse.tmp", "olddir\\old2.tmp" };
            foreach (var nm in names)
            {
                var fp = Path.Combine(tmp, nm);
                File.WriteAllBytes(fp, small);
                if (nm != "new.tmp") { File.SetCreationTimeUtc(fp, old); File.SetLastWriteTimeUtc(fp, old); }
            }
            File.SetAttributes(Path.Combine(tmp, "readonly.tmp"), FileAttributes.ReadOnly);
            Directory.SetCreationTimeUtc(oldDir, old); Directory.SetLastWriteTimeUtc(oldDir, old);
            var scan = TempClean.Find(new[] { tmp });
            check(scan.Files.Count == 3, "temp: old files found, new and read-only skipped: " + scan.Files.Count);
            int skipped;
            using (new FileStream(Path.Combine(tmp, "inuse.tmp"), FileMode.Open, FileAccess.Read, FileShare.Read))
                TempClean.Delete(scan, out skipped);
            check(!File.Exists(Path.Combine(tmp, "old.tmp")) && !Directory.Exists(oldDir), "temp: old file and emptied old folder deleted");
            check(File.Exists(Path.Combine(tmp, "new.tmp")) && File.Exists(Path.Combine(tmp, "readonly.tmp")) && File.Exists(Path.Combine(tmp, "inuse.tmp")) && skipped == 1,
                "temp: new, read-only and in-use files kept");
            check(Directory.Exists(tmp), "temp: the temp folder itself kept");

            // Protected files: path rules only, nothing is deleted here.
            string why, win = Environment.GetFolderPath(Environment.SpecialFolder.Windows);
            string prof = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
            string pf = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles);
            check(Safety.Check(Path.Combine(win, @"System32\kernel32.dll"), false, out why) == Safety.Block, "safety: Windows files refused");
            check(Safety.Check(win, true, out why) == Safety.Block, "safety: the Windows folder refused");
            check(Safety.Check(Path.Combine(Path.GetPathRoot(win), "pagefile.sys"), false, out why) == Safety.Block, "safety: page file refused");
            check(Safety.Check(prof, true, out why) == Safety.Block && Safety.Check(Path.GetDirectoryName(prof), true, out why) == Safety.Block,
                "safety: Users and profile folders refused");
            check(Safety.Check(pf, true, out why) == Safety.Block, "safety: Program Files itself refused");
            check(Safety.Check(Path.Combine(pf, @"SomeApp\app.dll"), false, out why) == Safety.Warn, "safety: app files warned");
            check(Safety.Check(Path.Combine(prof, @"AppData\Roaming\SomeApp"), true, out why) == Safety.Warn, "safety: app settings warned");
            check(Safety.Check(Path.Combine(prof, @"Downloads\movie.mp4"), false, out why) == Safety.Ok, "safety: own downloads allowed");
            check(Safety.Check(Path.Combine(Path.GetTempPath(), "old.tmp"), false, out why) == Safety.Ok, "safety: temp files allowed");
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
# Wait for a running copy to really exit: right after Stop-Process its exe is still locked and the build fails.
Get-Process FolderSizes -ErrorAction SilentlyContinue | Stop-Process -Force -PassThru -ErrorAction SilentlyContinue | Wait-Process -Timeout 15 -ErrorAction SilentlyContinue
# A copy started with "Run as admin" can't be closed from here.
if (Get-Process FolderSizes -ErrorAction SilentlyContinue) { throw "Folder Sizes is still open (probably as admin). Close its window, then run this again." }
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
