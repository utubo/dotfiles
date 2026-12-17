vim9script

def OK(j: any, s: any)
	echow 'OK.'
enddef

def RefreshSigns()
	silent! GitGutter
	echow 'OK.'
enddef

# system with echo
def System(cmd: list<string>)
	echow cmd->join(' ')
	for result in systemlist(cmd)
		echow result
	endfor
enddef

export def Add(...args: list<string>)
	const current_dir = getcwd()
	try
		chdir(expand('%:p:h'))
		const dryrun = ['git', 'add', '--dry-run'] + args
		echoh MoreMsg
		echo dryrun->join(' ')
		const lines = systemlist(dryrun)
		if !!v:shell_error
			echoh ErrorMsg
			echo lines
			return
		endif
		if !lines
			echo 'Nothing specified, nothing added.'
			return
		endif
		for item in lines
			execute 'echoh' (item =~# '^remove' ? 'DiffDelete' : 'DiffAdd')
			echo item
		endfor
		echoh Question
		const yn = input('execute ? (Y/n) > ', 'y')
		if yn ==# 'y' || yn ==# "\r"
			echoh Normal
			System(['git', 'add'] + args)
			redraw
		else
			echoh Normal
			redraw
			echow 'Canceled.'
		endif
	finally
		echoh Normal
		chdir(current_dir)
	endtry
enddef

export def ConventionalCommits(a: any, l: string, p: number): list<string>
	return ['✨feat:', '🐞fix:', '✏️typo:', '📝docs:', '🔨refactor:', '🎨style:', '✅test:', '⏪revert:', '🔀merge', '🔧chore:', '🎉release:', '💔broke:']
enddef

export def Commit(msg: string)
	System(['git', 'commit', '-m', msg])
	RefreshSigns()
enddef

export def Amend(msg: string)
	System(['git', 'commit', '--amend', '-m', msg])
enddef

export def GetLastCommitMessage(): string
	return systemlist(['git', 'log', '-1', '--pretty=%B'])[0]
enddef

export def Push(...args: list<string>)
	System(['git', 'push'] + args)
	RefreshSigns()
enddef

export def TagPush(tagname: string)
	System(['git', 'tag', tagname])
	System(['git', 'push', 'origin', tagname])
enddef

export def SetCmdlineForAmend()
	au SafeState * ++once setcmdline($'GitAmend {GetLastCommitMessage()}')
	feedkeys(':', 'n')
enddef

export def Sync()
	System(['git', 'fetch', 'origin'])
	System(['git', 'reset', '@{u}', '--hard'])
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

# 差分のあるファイルをvim-popselectで表示 {{{
export def PopSelectDiffFiles()
	var root = systemlist('git rev-parse --show-toplevel')[0]
	var f = systemlist('git diff --name-only')
	var items = f->map((_, v) => simplify(root .. '/' .. v))
	popselect#files#Popup(items, {
		title: 'Project files',
		root: root,
		oncomplete: (item) => {
			execute 'edit' item.target
			Gvdiffsplit
		},
  })
enddef
# }}}

# NOTE: ここに定義するとこのファイルが読み込まれるまで有効にならないけどまぁいいか
command! -nargs=* GitAdd vimrc#git#Add(<f-args>)
command! -nargs=1 -complete=customlist,vimrc#git#ConventionalCommits GitCommit vimrc#git#Commit(<q-args>)
command! -nargs=1 -complete=customlist,vimrc#git#ConventionalCommits GitAmend vimrc#git#Amend(<q-args>)
command! -nargs=* GitPush vimrc#git#Push(<f-args>)
command! -nargs=1 GitTagPush vimrc#git#TagPush(<q-args>)

au vimrc Filetype fugitive {
	nmap <buffer> <Space>d =
	au SafeState * ++once search('^\(Unstaged\|Staged\|Untracked\)') | normal! zo
}
