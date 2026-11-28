export function ownershipOnlyRules(rules) {
  const enforced = 'return hasVerifiedEmail() && exists(profilePath)\n        && completeUserProfile(get(profilePath).data);';
  if (rules.split(enforced).length !== 2) {
    throw new Error('Expected exactly one feature-level verification gate');
  }
  return rules.replace(enforced, 'return request.auth != null && exists(profilePath)\n        && completeUserProfile(get(profilePath).data);');
}
