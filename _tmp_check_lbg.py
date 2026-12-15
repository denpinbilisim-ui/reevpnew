import sqlite3, os, glob
for db in glob.glob('instance/*.db') + glob.glob('*.db'):
    try:
        c = sqlite3.connect(db)
        rows = list(c.execute("SELECT key, value FROM site_setting WHERE key LIKE '%login%'"))
        if rows:
            print(db)
            for r in rows:
                print('  ', r)
    except Exception:
        pass
# uploads klasorunde login_bg dosyalari
ups = glob.glob('static/uploads/login_bg_*')
print('login_bg dosyalari:', ups)
