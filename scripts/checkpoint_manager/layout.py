"""Presentation only: action handlers remain in desktop.py."""
from pathlib import Path
import os
import tkinter as tk
from tkinter import ttk

from .blender_views import VIEW_LABELS
from .ui_widgets import (PAGE, CARD, TEXT, MUTED, Badge, Button, Disclosure,
                         RoundedCard, ScrollablePage, StatusLight, font_size, NumberInput, Toggle)


def _dark_titlebar(root):
    if os.name != 'nt':
        return
    def mapped(event):
        if event.widget != root:
            return
        import ctypes
        try:
            user32 = ctypes.windll.user32
            user32.GetAncestor.argtypes = [ctypes.c_void_p, ctypes.c_uint]
            user32.GetAncestor.restype = ctypes.c_void_p
            handle = user32.GetAncestor(root.winfo_id(), 2)
            attribute = ctypes.windll.dwmapi.DwmSetWindowAttribute
            attribute.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_void_p, ctypes.c_uint]
            # Unsupported attributes on older Windows simply return HRESULT.
            for key, value in [(20, 1), (35, 0x202020), (36, 0xEDEDED)]:
                data = ctypes.c_uint(value)
                attribute(handle, key, ctypes.byref(data), ctypes.sizeof(data))
        except (AttributeError, OSError, tk.TclError):
            pass
    root.bind('<Map>', mapped, add='+')


def build_layout(app):
    root = app.root
    root.title('DevDock')
    root.geometry(f'{min(1400, root.winfo_screenwidth() - 80)}x{min(980, root.winfo_screenheight() - 100)}')
    root.minsize(960, 660)
    root.configure(background=PAGE)
    _dark_titlebar(root)
    style = ttk.Style(root)
    style.theme_use('clam')
    style.configure('.', font=('Segoe UI', font_size(9)))
    style.configure('TFrame', background=PAGE)
    style.configure('Page.TFrame', background=PAGE)
    style.configure('Card.TFrame', background=CARD)
    style.configure('Line.TFrame', background='#333333')
    for name, options in {
        'Card': {}, 'Muted': {'foreground': MUTED, 'font': ('Segoe UI', font_size(8))},
        'CardTitle': {'font': ('Segoe UI', font_size(11), 'bold'), 'foreground': '#f4f4f4'},
        'Title': {'font': ('Segoe UI', font_size(17), 'bold'), 'foreground': '#f4f4f4'},
        'DialogTitle': {'font': ('Segoe UI', font_size(14), 'bold')},
        'Mono': {'foreground': '#9dbbe2', 'font': ('Consolas', font_size(8))},
        'MonoMuted': {'foreground': '#979797', 'font': ('Consolas', font_size(8))},
    }.items():
        style.configure(name + '.TLabel', **{'background': CARD, 'foreground': TEXT, **options})
    style.configure('TCheckbutton', background=CARD, foreground=TEXT, padding=2, font=('Segoe UI', font_size(8)))
    style.map('TCheckbutton', background=[('active', CARD)], indicatorbackground=[('selected', '#245a9a'), ('!selected', PAGE)], indicatorforeground=[('selected', '#ffffff')])
    style.configure('TSpinbox', fieldbackground=PAGE, foreground=TEXT, arrowcolor=MUTED, bordercolor='#454545', padding=3)
    style.configure('Dark.Vertical.TScrollbar', background='#444444', troughcolor=PAGE, arrowcolor=MUTED,
                    bordercolor=PAGE, lightcolor=PAGE, darkcolor=PAGE, borderwidth=0, width=10)
    style.map('Dark.Vertical.TScrollbar', background=[('active', '#555555'), ('!active', '#444444')])
    style.configure('Dark.Horizontal.TScrollbar', background='#444444', troughcolor=PAGE, arrowcolor=MUTED,
                    bordercolor=PAGE, lightcolor=PAGE, darkcolor=PAGE, borderwidth=0, width=10)
    style.map('Dark.Horizontal.TScrollbar', background=[('active', '#555555'), ('!active', '#444444')])
    app.page = ScrollablePage(root)
    app.page.pack(fill='both', expand=True)
    app.page.blocked = lambda: app.dialog.active
    page = app.page.content

    def card():
        frame = RoundedCard(page, padding=20)
        frame.pack(fill='x', pady=(0, 13))
        return frame.body

    def row(parent, **pack):
        frame = ttk.Frame(parent, style='Card.TFrame')
        frame.pack(fill='x', **pack)
        return frame

    def responsive_pair(container, left, right):
        state = {'stacked': False}
        def resize(event):
            stacked = event.width < left.winfo_reqwidth() + right.winfo_reqwidth() + 24
            if stacked == state['stacked']:
                return
            state['stacked'] = stacked
            left.pack_forget()
            right.pack_forget()
            if stacked:
                left.pack(side='top', fill='x')
                right.pack(side='top', anchor='e', pady=(12, 0))
            else:
                left.pack(side='left', fill='x', expand=True)
                right.pack(side='right', padx=(10, 0))
        container.bind('<Configure>', resize)

    header = card()
    title = row(header)
    brand = ttk.Frame(title, style='Card.TFrame')
    brand.pack(side='left', fill='x', expand=True)
    actions = ttk.Frame(title, style='Card.TFrame')
    actions.pack(side='right', padx=(10, 0))
    assets = Path(__file__).with_name('assets')
    try:
        app.header_icon = tk.PhotoImage(file=str(assets / 'devdock-64.png'))
        ttk.Label(brand, image=app.header_icon, style='Card.TLabel').pack(side='left', padx=(0, 14))
        if os.name == 'nt':
            root.iconbitmap(str(assets / 'devdock-transparent.ico'))
        else:
            root.iconphoto(True, app.header_icon)
    except tk.TclError:
        app.header_icon = None
    heading = ttk.Frame(brand, style='Card.TFrame')
    heading.pack(side='left')
    ttk.Label(heading, text='DevDock', style='Title.TLabel').pack(anchor='w')
    ttk.Label(heading, text=f'Checkpoint cục bộ · Push thủ công · {len(app.configs)} repository riêng biệt', style='Muted.TLabel').pack(anchor='w', pady=(3, 0))
    Button(actions, '✓  Bật tự commit tất cả', app.resume_all, kind='success').pack(side='right')
    Button(actions, '●  Tạm dừng tất cả', app.pause_all).pack(side='right', padx=8)
    responsive_pair(title, brand, actions)
    ttk.Frame(header, height=1, style='Line.TFrame').pack(fill='x', pady=(15, 12))
    toolbar = row(header)
    ttk.Label(toolbar, text='Quét mỗi', style='Muted.TLabel').pack(side='left')
    app.interval_input = NumberInput(toolbar, app.interval_var, app.apply_interval)
    app.interval_input.pack(side='left', padx=10)
    ttk.Label(toolbar, text='giây', style='Muted.TLabel').pack(side='left')
    Button(toolbar, 'Áp dụng', app.apply_interval, kind='subtle', small=True).pack(side='left', padx=8)
    mode = row(header, pady=(12, 0))
    app.activity_light = StatusLight(mode, panel=True)
    app.activity_light.pack(side='left', padx=(0, 6))
    app.mode_badge = Badge(mode, variable=app.mode_var, kind='neutral')
    app.mode_badge.pack(side='left')
    ttk.Label(header, textvariable=app.countdown_var, style='MonoMuted.TLabel').pack(anchor='w', pady=(7, 0))

    godot = card()
    title = row(godot)
    app.godot_copy_buttons = {}
    labs = row(godot, pady=(8, 0))
    for key, attr, label, callback, kind in (
        ('godot', 'gameplay_button', 'Chạy gameplay chính', app.open_main_gameplay, 'primary'),
        ('mechanic-lab', 'mechanic_lab_button', 'Mở MechanicLab', app.open_mechanic_lab, 'normal'),
        ('the-creek', 'the_creek_button', 'Mở The Creek', app.open_the_creek, 'normal'),
        ('building-lab', 'building_lab_button', 'Mở Building', app.open_building_lab, 'normal'),
        ('evergreen-lab', 'evergreen_lab_button', 'Mở Evergreen Lab', app.open_evergreen_lab, 'normal'),
    ):
        parent = labs if key in ('building-lab', 'evergreen-lab') else title
        group = ttk.Frame(parent, style='Card.TFrame')
        group.pack(side='right', padx=(12, 0))
        launch = Button(group, label, callback, kind=kind)
        launch.pack(side='left', padx=(0, 3))
        setattr(app, attr, launch)
        copy = Button(group, 'Copy path', lambda scene=key: app.copy_godot_scene_path(scene),
                      kind='ghost', small=True)
        copy.pack(side='left')
        app.godot_copy_buttons[key] = copy
    ttk.Label(title, text='Godot', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(title, text='Cảnh mặc định của Cyan Sanctum (F5)', style='Muted.TLabel').pack(anchor='w', pady=(4, 0))

    art = row(card())
    app.art_direction_lab_button = Button(art, 'Mở Art Direction Lab', app.open_art_direction_lab, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('art-direction-lab'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['art-direction-lab'] = path
    path.pack(side='right')
    app.art_direction_lab_button.pack(side='right', padx=8)
    ttk.Label(art, text='Phong cách đồ họa', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Oak Mart · So sánh ba phương án cùng Jade', style='Muted.TLabel').pack(anchor='w')

    art = row(card())
    app.art_direction_v3_button = Button(art, 'Mở Art Direction Lab V3', app.open_art_direction_v3, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('art-direction-v3'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['art-direction-v3'] = path
    path.pack(side='right')
    app.art_direction_v3_button.pack(side='right', padx=8)
    ttk.Label(art, text='Art Direction V3 · Voxel Low Poly', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Tán lá 2D · Nhà ngoại ô · Quick Mart', style='Muted.TLabel').pack(anchor='w')

    art = row(card())
    app.art_direction_v2_button = Button(art, 'Mở Art Direction Lab V2', app.open_art_direction_v2, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('art-direction-v2'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['art-direction-v2'] = path
    path.pack(side='right')
    app.art_direction_v2_button.pack(side='right', padx=8)
    ttk.Label(art, text='Art Direction V2 · Stylized Voxel', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Oak Mart · Nhà ở · Gara', style='Muted.TLabel').pack(anchor='w')

    art = row(card())
    app.wilderness_button = Button(art, 'Mở Wilderness Lab', app.open_wilderness, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('wilderness'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['wilderness'] = path
    path.pack(side='right')
    app.wilderness_button.pack(side='right', padx=8)
    ttk.Label(art, text='Wilderness · The First Cottage', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Jade · Góc nhìn thứ ba · H xem phím', style='Muted.TLabel').pack(anchor='w')

    art = row(card())
    app.architecture_button = Button(art, 'Mở Architecture Lab', app.open_architecture, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('architecture'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['architecture'] = path
    path.pack(side='right')
    app.architecture_button.pack(side='right', padx=8)
    ttk.Label(art, text='Architecture · Nghiên cứu công trình', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Cối xay gió · Ánh sáng · Texture và UV', style='Muted.TLabel').pack(anchor='w')

    art = row(card())
    app.eastgate_button = Button(art, 'Mở Eastgate Mall', app.open_eastgate, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('eastgate'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['eastgate'] = path
    path.pack(side='right')
    app.eastgate_button.pack(side='right', padx=8)
    ttk.Label(art, text='Eastgate Mall · Greyford', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Mira · Mall bỏ hoang hai tầng · Tab đổi khu', style='Muted.TLabel').pack(anchor='w')

    art = row(card())
    app.greyford_v2_button = Button(art, 'Mở Greyford V2', app.open_greyford_v2, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('greyford-v2'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['greyford-v2'] = path
    path.pack(side='right')
    app.greyford_v2_button.pack(side='right', padx=8)
    ttk.Label(art, text='Greyford V2 · Orchard Lane', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Thị trấn bỏ hoang · Jade · M mở bản đồ', style='Muted.TLabel').pack(anchor='w')

    art = row(card())
    app.greyford_lab_button = Button(art, 'Mở Greyford Lab', app.open_greyford_lab, kind='primary')
    path = Button(art, 'Copy path', lambda: app.copy_godot_scene_path('greyford-lab'),
                  kind='ghost', small=True)
    app.godot_copy_buttons['greyford-lab'] = path
    path.pack(side='right')
    app.greyford_lab_button.pack(side='right', padx=8)
    ttk.Label(art, text='Greyford · Sinh tồn', style='CardTitle.TLabel').pack(anchor='w')
    ttk.Label(art, text='Phố bỏ hoang · Blocky Realism', style='Muted.TLabel').pack(anchor='w')

    bridge = card()
    title = row(bridge)
    ttk.Label(title, text='Blender MCP', style='CardTitle.TLabel').pack(side='left')
    app.blender_light = StatusLight(title, panel=True)
    app.blender_light.pack(side='left', padx=12)
    app.blender_light.set('idle', 'Đang kiểm tra…')
    Button(title, 'Kiểm tra ngay', app.refresh_blender, small=True).pack(side='right')
    Button(title, 'Chạy Blender MCP', app.start_blender, kind='success', small=True).pack(side='right', padx=8)
    if os.name == 'nt':
        Toggle(bridge, app.mcp_enabled, lambda: app.set_mcp_auto(app.mcp_enabled.get()),
               text='Tự kết nối khi đăng nhập Windows').pack(anchor='w')
    ttk.Label(bridge, textvariable=app.bridge_detail, style='Muted.TLabel', wraplength=980).pack(anchor='w', pady=(9, 12))
    ttk.Frame(bridge, height=1, style='Line.TFrame').pack(fill='x', pady=(0, 12))
    shortcuts = row(bridge)
    shortcut_groups = []
    for key, label in VIEW_LABELS.items():
        group = ttk.Frame(shortcuts, style='Card.TFrame')
        shortcut_groups.append(group)
        button = Button(group, 'Mở ' + label, lambda view=key: app.open_blender_view(view), small=True)
        button.pack(side='left', padx=(0, 3))
        app.view_buttons[key] = button
        copy = Button(group, 'Copy path', lambda view=key: app.copy_blender_view_path(view), kind='ghost', small=True)
        copy.pack(side='left')
        app.view_copy_buttons[key] = copy
    def arrange_shortcuts(event):
        used, line, column = 0, 0, 0
        for group in shortcut_groups:
            width = group.winfo_reqwidth() + 12
            if used and used + width > event.width:
                used, line, column = 0, line + 1, 0
            group.grid(row=line, column=column, sticky='w', padx=(0, 12), pady=(0 if line == 0 else 8, 0))
            used += width
            column += 1
    shortcuts.bind('<Configure>', arrange_shortcuts)
    # Initial grid mapping gives every group its natural width before resize.
    for column, group in enumerate(shortcut_groups):
        group.grid(row=0, column=column, sticky='w', padx=(0, 12))
    ttk.Label(bridge, text='MCP kiểm tra mỗi 3 giây', style='MonoMuted.TLabel').pack(anchor='e', pady=(8, 0))

    for index, config in enumerate(app.configs):
        panel = card()
        summary = row(panel)
        left = ttk.Frame(summary, style='Card.TFrame')
        left.pack(side='left', fill='x', expand=True)
        name = row(left)
        ttk.Label(name, text=config.name, style='CardTitle.TLabel').pack(side='left')
        light = StatusLight(name, panel=True)
        light.pack(side='left', padx=10)
        light.set('idle', 'Tạm dừng')
        app.repo_lights.append(light)
        metrics = row(left, pady=(8, 0))
        uncommitted = Badge(metrics, variable=app.uncommitted_vars[index], kind='warn')
        uncommitted.pack(side='left', padx=(0, 6))
        app.uncommitted_labels.append(uncommitted)
        pending = Badge(metrics, variable=app.pending_push_vars[index], kind='neutral')
        pending.pack(side='left', padx=(0, 8))
        app.pending_push_labels.append(pending)
        ttk.Label(metrics, textvariable=app.remote_extra_vars[index], style='MonoMuted.TLabel').pack(side='left')
        controls = ttk.Frame(summary, style='Card.TFrame')
        controls.pack(side='right', padx=(10, 0))
        toggle = Toggle(controls, app.auto_vars[index], lambda i=index: app.toggle_auto(i))
        toggle.pack(side='left', padx=(0, 12))
        app.auto_toggles.append(toggle)
        for label, command, kind in [
            ('Làm mới', lambda i=index: app.refresh_repository(i), 'ghost'), ('Xem thay đổi', lambda i=index: app.show_changes(i), 'ghost'),
            ('Commit ngay', lambda i=index: app.commit_now(i), 'primary'), ('Push', lambda i=index: app.push_now(i), 'ghost'),
        ]:
            button = Button(controls, label, command, kind=kind, small=True)
            button.pack(side='left', padx=(3, 0))
            app.action_buttons.append(button)
        responsive_pair(summary, left, controls)
        section = Disclosure(panel, 'Chi tiết Git & ' + ('Thông báo lưu ý' if config.require_private else 'Đường dẫn thư mục'), app.branch_vars[index], expanded=config.require_private)
        app.repo_sections.append(section)
        details = section.content
        if config.require_private:
            warning = tk.Frame(details, background='#302a1e', highlightbackground='#52462f', highlightthickness=1, padx=10, pady=9)
            warning.pack(fill='x', pady=(0, 10))
            tk.Label(warning, text='⚠  DevDock kiểm tra repository ở chế độ PRIVATE trước khi push.',
                     background='#302a1e', foreground='#e9c46b', font=('Segoe UI', font_size(8)), anchor='w', wraplength=930, justify='left').pack(fill='x')
        path = tk.Label(details, text='▱  ' + str(config.path), background=PAGE, foreground='#b3c3d8', anchor='w', padx=10, pady=8, font=('Consolas', font_size(8)))
        path.pack(fill='x', pady=(0, 9))
        grid = ttk.Frame(details, style='Card.TFrame')
        grid.pack(fill='x')
        grid.columnconfigure((0, 1), weight=1)
        for n, (label, variable) in enumerate([
            ('Nhánh: ', app.branch_vars[index]), ('HEAD: ', app.head_detail_vars[index]),
            ('Upstream: ', app.upstream_detail_vars[index]), ('Checkpoint trong app: ', app.checkpoint_detail_vars[index]),
        ]):
            cell = ttk.Frame(grid, style='Card.TFrame')
            cell.grid(row=n // 2, column=n % 2, sticky='w', pady=3)
            ttk.Label(cell, text=label, style='MonoMuted.TLabel').pack(side='left')
            ttk.Label(cell, textvariable=variable, style='Mono.TLabel').pack(side='left')
        ttk.Frame(details, height=1, style='Line.TFrame').pack(fill='x', pady=7)
        ttk.Label(details, textvariable=app.counts_detail_vars[index], style='Mono.TLabel').pack(anchor='w')
        ttk.Label(details, textvariable=app.repo_text[index], style='Muted.TLabel', wraplength=940).pack(anchor='w', pady=(5, 0))

    log = card()
    title = row(log)
    ttk.Label(title, text='●  NHẬT KÝ', style='Mono.TLabel').pack(side='left')
    ttk.Label(title, text='Trạng thái thời gian thực', style='MonoMuted.TLabel').pack(side='right')
    area = row(log, pady=(10, 0))
    app.log_widget = tk.Text(area, height=6, background=PAGE, foreground='#d0d0d0', insertbackground=TEXT,
                             font=('Consolas', font_size(8)), relief='flat', borderwidth=0, wrap='word', padx=10, pady=8)
    scroll = ttk.Scrollbar(area, command=app.log_widget.yview, style='Dark.Vertical.TScrollbar')
    scroll.pack(side='right', fill='y')
    app.log_widget.pack(side='left', fill='both', expand=True)
    app.log_widget.configure(yscrollcommand=scroll.set, state='disabled')
    ttk.Label(page, text='Đóng app = dừng hẹn giờ. Bỏ qua file đang ghi; không có thay đổi hợp lệ thì không tạo commit.', background=PAGE, foreground='#929292', font=('Segoe UI', font_size(8))).pack(anchor='center', pady=(1, 8))
