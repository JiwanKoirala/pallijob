export function ownershipOnlyRules(rules) {
  const enforced = 'function canUseProtectedFeatures() {\n      return hasVerifiedEmail();';
  if (rules.split(enforced).length !== 2) {
    throw new Error('Expected exactly one feature-level verification gate');
  }
  return rules.replace(enforced, 'function canUseProtectedFeatures() {\n      return request.auth != null;');
}
