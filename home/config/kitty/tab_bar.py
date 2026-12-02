# slanted tabs that split the bar width equally, title centered;
# active filled with the accent; inactive in the theme's tab background, every other one darker,
# with accent-colored text; a gap between;
# the row's outer edges (first tab's left, last tab's right) are straight
from kitty.fast_data_types import Screen
from kitty.rgb import alpha_blend
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb, draw_title
from kitty.utils import color_as_int

LEFT, RIGHT = "\ue0ba", "\ue0bc"


def rgb(color):
    return as_rgb(color_as_int(color))


def draw_tab(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    before: int,
    max_tab_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    fg = screen.cursor.fg
    bar = rgb(draw_data.default_bg)
    if tab.is_active:
        bg = rgb(draw_data.active_bg)
    else:
        fg = rgb(draw_data.active_bg)
        # the title template's {fmt.fg.tab} takes the theme's inactive text color: make it the accent too
        draw_data = draw_data._replace(inactive_fg=draw_data.active_bg)
        shade = 1.0 if index % 2 else 0.5
        bg = rgb(alpha_blend(draw_data.inactive_bg, draw_data.default_bg, shade))
    start = screen.cursor.x
    body = max(1, max_tab_length - 2)
    if is_last:  # stretch to the window edge, equal slots leave a remainder there
        body = max(1, screen.columns - start - 2)

    # left slant
    screen.cursor.fg, screen.cursor.bg = bg, bar
    if index == 1:
        screen.cursor.bg = bg
        screen.draw(" ")
    else:
        screen.draw(LEFT)

    # measure the title, then redraw it centered over the filled body
    screen.cursor.fg, screen.cursor.bg = fg, bg
    title_start = screen.cursor.x
    draw_title(draw_data, screen, tab, index, max(1, body - 2))
    width = screen.cursor.x - title_start
    screen.cursor.x = title_start
    screen.cursor.fg, screen.cursor.bg = fg, bg
    screen.draw(" " * body)
    screen.cursor.x = title_start + max(0, (body - width) // 2)
    draw_title(draw_data, screen, tab, index, width)
    screen.cursor.x = title_start + body

    # right slant, then the empty cell kitty leaves after each tab
    screen.cursor.fg, screen.cursor.bg = bg, bar
    if is_last:
        screen.cursor.bg = bg
        screen.draw(" ")
    else:
        screen.draw(RIGHT)
    end = screen.cursor.x
    if not is_last:
        screen.draw(" ")
    screen.cursor.fg, screen.cursor.bg = fg, bar
    return end
