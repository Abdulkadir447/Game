"""Explicit demo-only cutoff policy; does not grant production spending authority."""
from datetime import date
from .rules import load_rulebook, RuleError


def judge_mode(today, *, verified_session=False, qualified_hosted=False, release='demo'):
    if type(today) is not date or type(verified_session) is not bool or type(qualified_hosted) is not bool or release not in ('demo', 'production'):
        raise RuleError('invalid_release_policy_input')
    if verified_session and qualified_hosted:
        return 'hosted_qualified'
    if release == 'production':
        return 'pending_hosted_launch_gate'
    cutoff = date.fromisoformat(load_rulebook()['judge']['sprint_end_date'])
    if today > cutoff and not verified_session:
        return 'local_provisional_demo_isolated_save'
    return 'pending_hosted_qualification'
