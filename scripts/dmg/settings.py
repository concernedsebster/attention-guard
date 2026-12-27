# Look of the disk image window, for dmgbuild. build-app.sh passes the app.
import os.path
app = defines['app']
files = [app]
symlinks = {'Applications': '/Applications'}
format = 'UDZO'
filesystem = 'HFS+'
background = 'scripts/dmg/background.png'  # dmgbuild also finds background@2x.png
window_rect = ((240, 220), (600, 400))
default_view = 'icon-view'
show_toolbar = show_status_bar = show_sidebar = show_pathbar = show_tab_view = False
icon_size = 112
text_size = 13
icon_locations = {os.path.basename(app): (150, 180), 'Applications': (450, 180)}
# Do not use hide_extensions: it writes data onto the app, and that breaks its signature.
