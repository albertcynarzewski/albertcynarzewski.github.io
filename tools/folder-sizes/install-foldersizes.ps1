# Folder Sizes installer: builds a tiny app and adds "Show folder sizes" to the right-click menu.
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
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

class DirNode
{
    public string Name, FullPath;
    public long Size, Files;
    public bool Denied;
    public List<DirNode> Kids = new List<DirNode>();
}

static class Scanner
{
    public static int Folders;

    static bool Skip(FileSystemInfo fi) { return (fi.Attributes & FileAttributes.ReparsePoint) != 0; }
    static bool IsDir(FileSystemInfo fi) { return (fi.Attributes & FileAttributes.Directory) != 0; }
    static int BySize(DirNode a, DirNode b) { return b.Size.CompareTo(a.Size); }

    public static DirNode ScanRoot(string path)
    {
        var root = new DirNode { Name = path, FullPath = path };
        var subdirs = new List<string>();
        try
        {
            foreach (var fi in new DirectoryInfo(path).EnumerateFileSystemInfos())
            {
                if (Skip(fi)) continue;
                if (IsDir(fi)) subdirs.Add(fi.FullName);
                else { root.Size += ((FileInfo)fi).Length; root.Files++; }
            }
        }
        catch { root.Denied = true; }

        var kids = new DirNode[subdirs.Count];
        Parallel.For(0, subdirs.Count, new ParallelOptions { MaxDegreeOfParallelism = 4 },
            i => { kids[i] = Scan(subdirs[i]); });
        foreach (var k in kids)
        {
            root.Kids.Add(k); root.Size += k.Size; root.Files += k.Files;
            if (k.Denied) root.Denied = true;
        }
        root.Kids.Sort(BySize);
        return root;
    }

    static DirNode Scan(string path)
    {
        var n = new DirNode { Name = Path.GetFileName(path), FullPath = path };
        Interlocked.Increment(ref Folders);
        try
        {
            foreach (var fi in new DirectoryInfo(path).EnumerateFileSystemInfos())
            {
                if (Skip(fi)) continue;
                if (IsDir(fi))
                {
                    var k = Scan(fi.FullName);
                    n.Kids.Add(k); n.Size += k.Size; n.Files += k.Files;
                    if (k.Denied) n.Denied = true;
                }
                else { n.Size += ((FileInfo)fi).Length; n.Files++; }
            }
        }
        catch { n.Denied = true; }
        n.Kids.Sort(BySize);
        return n;
    }
}

class Row
{
    public bool IsDir;
    public long Size, Files;
    public DirNode Dir;
    public string FilePath, Type;
}

class Sorter : IComparer
{
    public int Col = 1;
    public bool Desc = true;
    public int Compare(object x, object y)
    {
        var a = (Row)((ListViewItem)x).Tag;
        var b = (Row)((ListViewItem)y).Tag;
        int r;
        if (Col == 0)
        {
            if (a.IsDir != b.IsDir) return a.IsDir ? -1 : 1;
            r = string.Compare(((ListViewItem)x).Text, ((ListViewItem)y).Text, StringComparison.CurrentCultureIgnoreCase);
        }
        else if (Col == 3) r = a.Files.CompareTo(b.Files);
        else if (Col == 4) r = string.Compare(a.Type, b.Type, StringComparison.CurrentCultureIgnoreCase);
        else r = a.Size.CompareTo(b.Size);
        return Desc ? -r : r;
    }
}

class MainForm : Form
{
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
    [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)]
    static extern int SetWindowTheme(IntPtr h, string app, string id);

    string rootPath;
    float scale = 1f;
    TreeView tree = new TreeView();
    ListView list = new ListView();
    ImageList icons = new ImageList();
    ToolStripLabel addr = new ToolStripLabel();
    ToolStripStatusLabel status = new ToolStripStatusLabel();
    ToolStripProgressBar progress = new ToolStripProgressBar();
    System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
    Sorter sorter = new Sorter();
    Dictionary<string, KeyValuePair<int, string>> iconCache = new Dictionary<string, KeyValuePair<int, string>>();
    int folderIcon;

    public MainForm(string path)
    {
        rootPath = path;
        Font = new Font("Segoe UI", 9f);
        using (var g = CreateGraphics()) scale = g.DpiX / 96f;
        Text = "Folder sizes - " + path;
        Width = S(1050); Height = S(680);
        StartPosition = FormStartPosition.CenterScreen;
        try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

        icons.ColorDepth = ColorDepth.Depth32Bit;
        icons.ImageSize = SystemInformation.SmallIconSize;
        folderIcon = GetIcon("folder", true).Key;

        // Toolbar
        var bar = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Padding = new Padding(S(4)) };
        var up = new ToolStripButton("↑  Up");
        up.Click += delegate { GoUp(); };
        var rescan = new ToolStripButton("⟳  Rescan");
        rescan.Click += delegate { StartScan(); };
        bar.Items.Add(up);
        bar.Items.Add(rescan);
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
        tree.ItemHeight = S(24);
        tree.BeforeExpand += Tree_BeforeExpand;
        tree.AfterSelect += delegate (object s, TreeViewEventArgs e) { if (e.Node != null) ShowList((DirNode)e.Node.Tag); };

        // List (right)
        list.Dock = DockStyle.Fill;
        list.View = View.Details;
        list.FullRowSelect = true;
        list.SmallImageList = icons;
        list.BorderStyle = BorderStyle.None;
        list.HideSelection = false;
        list.Columns.Add("Name", S(260));
        list.Columns.Add("Size", S(90), HorizontalAlignment.Right);
        list.Columns.Add("% of folder", S(210));
        list.Columns.Add("Files", S(80), HorizontalAlignment.Right);
        list.Columns.Add("Type", S(150));
        list.ListViewItemSorter = sorter;
        list.ColumnClick += delegate (object s, ColumnClickEventArgs e)
        {
            if (sorter.Col == e.Column) sorter.Desc = !sorter.Desc;
            else { sorter.Col = e.Column; sorter.Desc = e.Column != 0 && e.Column != 4; }
            list.Sort();
        };
        list.DoubleClick += delegate { OpenSelected(); };
        list.KeyDown += delegate (object s, KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Enter) OpenSelected();
            else if (e.KeyCode == Keys.Back) GoUp();
        };

        var menu = new ContextMenuStrip();
        menu.Items.Add("Open", null, delegate { OpenSelected(); });
        menu.Items.Add("Show in File Explorer", null, delegate
        {
            string p = SelectedPath();
            if (p != null) Process.Start("explorer.exe", "/select,\"" + p + "\"");
        });
        menu.Items.Add("Copy path", null, delegate
        {
            string p = SelectedPath();
            if (p != null) Clipboard.SetText(p);
        });
        list.ContextMenuStrip = menu;

        var split = new SplitContainer { Dock = DockStyle.Fill, FixedPanel = FixedPanel.Panel1, SplitterWidth = S(5) };
        split.Panel1.Controls.Add(tree);
        split.Panel2.Controls.Add(list);

        var strip = new StatusStrip();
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

        Shown += delegate
        {
            split.SplitterDistance = S(340);
            try
            {
                SetWindowTheme(tree.Handle, "Explorer", null);
                SetWindowTheme(list.Handle, "Explorer", null);
            }
            catch { }
            StartScan();
        };
    }

    int S(int px) { return (int)(px * scale); }

    static string Fmt(long b)
    {
        if (b >= 1L << 30) return (b / 1073741824.0).ToString("0.00") + " GB";
        if (b >= 1L << 20) return (b / 1048576.0).ToString("0.0") + " MB";
        if (b >= 1024) return (b / 1024.0).ToString("0") + " KB";
        return b + " B";
    }

    KeyValuePair<int, string> GetIcon(string ext, bool dir)
    {
        string key = dir ? "<dir>" : ext.ToLowerInvariant();
        KeyValuePair<int, string> v;
        if (iconCache.TryGetValue(key, out v)) return v;
        var info = new SHFILEINFO();
        // SHGFI_ICON | SHGFI_SMALLICON | SHGFI_USEFILEATTRIBUTES | SHGFI_TYPENAME
        try
        {
            SHGetFileInfo(dir ? "folder" : "file" + ext, dir ? 0x10u : 0x80u, ref info,
                (uint)Marshal.SizeOf(info), 0x100 | 0x1 | 0x10 | 0x400);
        }
        catch { }
        int idx = -1;
        if (info.hIcon != IntPtr.Zero)
        {
            using (var ic = Icon.FromHandle(info.hIcon)) icons.Images.Add(ic);
            DestroyIcon(info.hIcon);
            idx = icons.Images.Count - 1;
        }
        string type = string.IsNullOrEmpty(info.szTypeName) ? (dir ? "Folder" : ext + " file") : info.szTypeName;
        v = new KeyValuePair<int, string>(idx, type);
        iconCache[key] = v;
        return v;
    }

    void StartScan()
    {
        tree.Nodes.Clear();
        list.Items.Clear();
        Scanner.Folders = 0;
        addr.Text = rootPath;
        progress.Visible = true;
        timer.Start();
        var sw = Stopwatch.StartNew();
        Task.Factory.StartNew(() => Scanner.ScanRoot(rootPath)).ContinueWith(t =>
        {
            if (IsDisposed) return;
            try
            {
                BeginInvoke(new Action(() =>
                {
                    timer.Stop();
                    progress.Visible = false;
                    if (t.IsFaulted) { status.Text = "Scan failed: " + t.Exception.InnerException.Message; return; }
                    var root = t.Result;
                    var tn = MakeNode(root);
                    tn.Text = root.FullPath + "   (" + Fmt(root.Size) + ")";
                    tree.Nodes.Add(tn);
                    tn.Expand();
                    tree.SelectedNode = tn;
                    Text = "Folder sizes - " + rootPath + "  (" + Fmt(root.Size) + ", scanned in " +
                        sw.Elapsed.TotalSeconds.ToString("0.0") + " s)";
                }));
            }
            catch { }
        });
    }

    TreeNode MakeNode(DirNode d)
    {
        var n = new TreeNode(d.Name + "   (" + Fmt(d.Size) + ")") { Tag = d, ImageIndex = folderIcon, SelectedImageIndex = folderIcon };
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

    void ShowList(DirNode d)
    {
        addr.Text = d.FullPath;
        long total = Math.Max(d.Size, 1);
        list.BeginUpdate();
        list.Items.Clear();
        foreach (var k in d.Kids)
            AddRow(k.Name, folderIcon, new Row { IsDir = true, Size = k.Size, Files = k.Files, Dir = k, Type = "Folder" }, total);
        int fileCount = 0;
        try
        {
            foreach (var f in new DirectoryInfo(d.FullPath).EnumerateFiles())
            {
                if ((f.Attributes & FileAttributes.ReparsePoint) != 0) continue;
                var ic = GetIcon(f.Extension, false);
                AddRow(f.Name, ic.Key, new Row { Size = f.Length, Files = 1, FilePath = f.FullName, Type = ic.Value }, total);
                fileCount++;
            }
        }
        catch { }
        list.Sort();
        list.EndUpdate();
        status.Text = d.Kids.Count + " folders, " + fileCount + " files here   |   Total " + Fmt(d.Size) +
            ", " + d.Files.ToString("N0") + " files inside" +
            (d.Denied ? "   |   Some folders could not be read (try running as admin)" : "");
    }

    void AddRow(string name, int icon, Row r, long total)
    {
        double pct = r.Size * 100.0 / total;
        int blocks = (int)Math.Round(pct / 10);
        var it = new ListViewItem(name, icon) { Tag = r };
        it.SubItems.Add(Fmt(r.Size));
        it.SubItems.Add(pct.ToString("0.0").PadLeft(5) + " %   " + new string('█', blocks) + new string('░', 10 - blocks));
        it.SubItems.Add(r.IsDir ? r.Files.ToString("N0") : "");
        it.SubItems.Add(r.Type);
        list.Items.Add(it);
    }

    string SelectedPath()
    {
        if (list.SelectedItems.Count == 0) return null;
        var r = (Row)list.SelectedItems[0].Tag;
        return r.IsDir ? r.Dir.FullPath : r.FilePath;
    }

    void OpenSelected()
    {
        if (list.SelectedItems.Count == 0) return;
        var r = (Row)list.SelectedItems[0].Tag;
        if (!r.IsDir)
        {
            try { Process.Start(r.FilePath); } catch { }
            return;
        }
        var p = tree.SelectedNode;
        if (p == null) return;
        p.Expand();
        foreach (TreeNode c in p.Nodes)
            if (c.Tag == r.Dir) { tree.SelectedNode = c; c.EnsureVisible(); break; }
    }

    void GoUp()
    {
        if (tree.SelectedNode != null && tree.SelectedNode.Parent != null)
            tree.SelectedNode = tree.SelectedNode.Parent;
    }
}

static class Program
{
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

    [STAThread]
    static void Main(string[] args)
    {
        string path = args.Length > 0 ? string.Join(" ", args) : Environment.CurrentDirectory;
        path = path.Trim().Trim('"');
        if (path.Length == 2 && path[1] == ':') path += "\\";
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
}

'@
Set-Content -Path "$dir\FolderSizes.cs" -Value $source -Encoding UTF8

Write-Host "1/3 Building app..." -ForegroundColor Cyan
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $csc)) { $csc = "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" }
if (-not (Test-Path $csc)) { throw "C# compiler not found. Install .NET Framework 4.8 from Microsoft and run this again." }
Get-Process FolderSizes -ErrorAction SilentlyContinue | Stop-Process -Force
Remove-Item $exe -ErrorAction SilentlyContinue
& $csc /nologo /optimize /target:winexe "/out:$exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Core.dll "$dir\FolderSizes.cs" | Out-Host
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

Write-Host "3/3 Adding 'foldersizes' command for the Explorer address bar..." -ForegroundColor Cyan
$ap = $hkcu.CreateSubKey("Software\Microsoft\Windows\CurrentVersion\App Paths\foldersizes.exe")
$ap.SetValue('', $exe)
$ap.Close()
Write-Host "    OK" -ForegroundColor Green

Write-Host ""
Write-Host "Installed!" -ForegroundColor Green
Write-Host "  - In any folder (like C:\): click the address bar, type  foldersizes  and press Enter"
Write-Host "  - Or Shift + right-click a folder, a drive or empty space > Show folder sizes"
Write-Host "    (Windows 11 normal right-click: it's under 'Show more options')"
}
catch {
    Write-Host ""
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ""
Read-Host "Press Enter to close"
