vim9script
def A(j: any, s: any)
echow 'OK.'
enddef
def B()
sil! GitGutter
echow 'OK.'
enddef
def C(a: list<string>)
echow a->join(' ')
for b in systemlist(a)
echow b
endfor
enddef
export def Add(...a: list<string>)
const b = getcwd()
try
chdir(expand('%:p:h'))
const c = ['git', 'add', '--dry-run'] + a
echoh MoreMsg
ec c->join(' ')
const d = systemlist(c)
if !!v:shell_error
echoh ErrorMsg
ec d
return
endif
if !d
ec 'Nothing specified, nothing added.'
return
endif
for e in d
exe 'echoh' (e =~# '^remove' ? 'DiffDelete' : 'DiffAdd')
ec e
endfor
echoh Question
const f = input('execute ? (Y/n) > ', 'y')
if f ==# 'y' || f ==# "\r"
echoh Normal
C(['git', 'add'] + a)
redraw
else
echoh Normal
redraw
echow 'Canceled.'
endif
finally
echoh Normal
chdir(b)
endtry
enddef
export def ConventionalCommits(a: any, l: string, p: number): list<string>
return ['✨feat:', '🐞fix:', '✏️typo:', '📝docs:', '🔨refactor:', '🎨style:', '✅test:', '⏪revert:', '🔀merge', '🔧chore:', '🎉release:', '💔broke:']
enddef
export def Commit(a: string)
C(['git', 'commit', '-m', a])
B()
enddef
export def Amend(a: string)
C(['git', 'commit', '--amend', '-m', a])
enddef
export def GetLastCommitMessage(): string
return systemlist(['git', 'log', '-1', '--pretty=%B'])[0]
enddef
export def Push(...a: list<string>)
C(['git', 'push'] + a)
B()
enddef
export def TagPush(a: string)
C(['git', 'tag', a])
C(['git', 'push', 'origin', a])
enddef
export def SetCmdlineForAmend()
au SafeState * ++once setcmdline($'GitAmend {GetLastCommitMessage()}')
feedkeys(':', 'n')
enddef
export def Sync()
C(['git', 'fetch', 'origin'])
C(['git', 'reset', '@{u}', '--hard'])
enddef
export def ShowMenu()
popselect#Popup([
{ shortcut: 'u', label: 'Git pull' },
{ shortcut: 'a', label: 'GitAdd -A' },
{ shortcut: 'c', label: 'GitCommit', feedkeys: "GitCommit \<Tab>" },
{ shortcut: 'A', label: 'Amend', fn: SetCmdlineForAmend },
{ shortcut: 'p', label: 'GitPush origin HEAD', wantenter: true},
{ shortcut: 'P', label: 'Git push --force-with-lease', wantenter: true},
{ shortcut: 'r', label: 'Git rebase -i HEAD~', wantenter: true},
{ shortcut: 'R', label: 'Git reset --soft main', wantenter: true},
{ shortcut: 't', label: 'GitTagPush', feedkeys: 'GitTagPush ' },
{ shortcut: 'l', label: 'Git log' },
{ shortcut: 's', label: 'Git status' },
{ shortcut: 'v', label: 'Gvdiffsplit' },
{ shortcut: 'd', label: 'Gdiffsplit' },
{ shortcut: 'G', label: ':G' },
{ shortcut: 'D', label: 'Popselect diff files', fn: PopSelectDiffFiles },
{ shortcut: 'C', label: 'Git checkout %' },
{ shortcut: 'S', label: 'Git restore -staged', feedkeys: 'Git restore -staged ' },
{ shortcut: 'm', label: 'Git fetch origin main:main|Git reset --soft main', wantenter: true},
{ shortcut: 'y', label: 'Sync', fn: Sync },
], {
oncomplete: (item) => {
if item->has_key('feedkeys')
feedkeys($":\<C-u>{item.feedkeys}")
elseif item->has_key('wantenter')
feedkeys($":\<C-u>{item.label}")
elseif item->has_key('fn')
call item.fn()
else
feedkeys($":\<C-u>{item.label}\<CR>")
endif
},
filter_focused: false,
title: 'Git',
})
enddef
export def PopSelectDiffFiles()
var a = systemlist('git rev-parse --show-toplevel')[0]
var f = systemlist('git diff --name-only')
var b = f->map((_, v) => simplify(a .. '/' .. v))
popselect#files#Popup(b, {
title: 'Project files',
root: a,
oncomplete: (item) => {
exe 'edit' item.target
Gvdiffsplit
},
})
enddef
com! -nargs=* GitAdd vimrc#git#Add(<f-args>)
com! -nargs=1 -complete=customlist,vimrc#git#ConventionalCommits GitCommit vimrc#git#Commit(<q-args>)
com! -nargs=1 -complete=customlist,vimrc#git#ConventionalCommits GitAmend vimrc#git#Amend(<q-args>)
com! -nargs=* GitPush vimrc#git#Push(<f-args>)
com! -nargs=1 GitTagPush vimrc#git#TagPush(<q-args>)
au vimrc Filetype fugitive {
nm <buffer> <Space>d =
au SafeState * ++once search('^\(Unstaged\|Staged\|Untracked\)')|normal! zo
}
