# Read by dmgbuild on the GitHub-hosted macOS runner.
import os
app = os.path.abspath(defines['app'])
files = [app]
symlinks = {'Applications': '/Applications'}
icon = os.path.join(app, 'Contents', 'Resources', 'AppIcon.icns')
background = os.path.abspath('Resources/Installer/background.png')
window_rect = ((180, 160), (640, 360))
icon_locations = {'Wakelane.app': (155, 188), 'Applications': (485, 188)}
hide_extensions = ['Wakelane.app']
icon_size = 100
text_size = 13
format = 'UDZO'
show_status_bar = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_tab_view = False
default_view = 'icon-view'
