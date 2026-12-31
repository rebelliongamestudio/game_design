class_name PostListener
extends NewsListener
## What the king is written of as it happens, though who tells of it stands below the post and cannot file a letter
## (NewsRegister): the crown's loans, a house in a foreign pay, and a town's new wall. An order that is only tried tells it into the copy,
## and the letter is written there alone.

const NAME := "post"


## The subject whose news it hears.
func subject() -> String:
	return NAME


## Hands post one piece of news.
func wake(repo: DataRepository, state: GameState, news: News) -> void:
	if news is LoanComesDue:
		var due := news as LoanComesDue
		MissiveLog.add(repo, state, RealmLetters.loan_due(repo, state, due.loan, due.months))
	elif news is LoanDefaulted:
		var ended := news as LoanDefaulted
		MissiveLog.add(repo, state, RealmLetters.loan_defaulted(repo, state, ended.loan, ended.paid, ended.taken))
	elif news is PlotFound:
		var plot := news as PlotFound
		MissiveLog.add(repo, state, RealmLetters.plot_found(repo, state, plot.kingdom, plot.family, plot.gold))
	elif news is WallStands:
		MissiveLog.add(repo, state, RealmLetters.wall_stands(state, (news as WallStands).town))
	else:
		super(repo, state, news)
