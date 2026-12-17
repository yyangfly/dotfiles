" 显示绝对行号（左侧显示 1, 2, 3...）
set number

" 显示相对行号（当前行显示绝对行号，上下显示距离当前行的行数）
" 强烈推荐开启！配合数字键+j/k可以快速上下跳转（例如按 5j 向下移动5行）
set relativenumber

" 1. 开启语法高亮（让代码有颜色）
syntax on

" 2. 搜索时高亮匹配项，并在输入下一个字符时智能更新
set hlsearch
set incsearch

" 3. 括号匹配高亮（光标在左括号时，右括号会闪烁）
set showmatch

" 4. 统一缩进为 4 个空格（写代码必备，避免 Tab 和空格混用报错）
set tabstop=4       " 一个 Tab 占 4 个空格宽度
set shiftwidth=4    " 自动缩进时使用 4 个空格
set expandtab       " 将 Tab 自动转换为空格

" 5. 显示当前光标所在的行和列（在右下角）
set ruler

" 6. 允许使用鼠标点击和滚动（对新手更友好）
set mouse=a

" 使用系统剪贴板
set clipboard=unnamedplus

" 鼠标或键盘选择文本后自动复制
set clipboard+=autoselectplus
