#!/bin/bash
# Collects the texts from the code, updates all translations and builds them into
# the widget. Needs gettext. New language: copy tasktag.pot to <language>.po first.
cd "$(dirname "$0")" || exit 1
domain=plasma_applet_org.algotrix.tasktag
(cd .. && xgettext --from-code=UTF-8 -L JavaScript --no-wrap --sort-by-file --add-location=file \
    -ki18n:1 -ki18nc:1c,2 -ki18np:1,2 -ki18ncp:1c,2,3 --package-name="TaskTag for Plasma" \
    -o po/tasktag.pot contents/ui/*.qml contents/ui/*.js) || exit 1
shopt -s nullglob
for file in *.po; do
    msgmerge --quiet --no-wrap --add-location=file --update --backup=none "$file" tasktag.pot
    mkdir -p "../contents/locale/${file%.po}/LC_MESSAGES"
    msgfmt --check-header --statistics -o "../contents/locale/${file%.po}/LC_MESSAGES/$domain.mo" "$file"
done
