# Portlane-style Finder layout; arrow is the only background artwork.
import os
app = os.path.abspath(defines['app'])
files = [app]
symlinks = {'Applications': '/Applications'}
icon = os.path.join(app, 'Contents', 'Resources', 'AppIcon.icns')
background = os.path.abspath('Resources/Installer/background.png')
window_rect = ((180, 160), (590, 240))
icon_locations = {'Wakelane.app': (142, 101), 'Applications': (442, 101)}
hide_extensions = []
icon_size = 88
text_size = 14
format = 'UDZO'
show_status_bar = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_tab_view = False
default_view = 'icon-view'
