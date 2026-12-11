# Mailane-style Finder layout: background contains text and arrow only.
import os
app = os.path.abspath(defines['app'])
files = [app]
symlinks = {'Applications': '/Applications'}
icon = os.path.join(app, 'Contents', 'Resources', 'AppIcon.icns')
background = os.path.abspath('Resources/Installer/background.tiff')
window_rect = ((180, 160), (740, 440))
icon_locations = {'Wakelane.app': (187, 198), 'Applications': (555, 198)}
hide_extensions = ['Wakelane.app']
icon_size = 120
text_size = 15
format = 'UDZO'
show_status_bar = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_tab_view = False
default_view = 'icon-view'
