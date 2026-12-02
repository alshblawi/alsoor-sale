import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/categories/domain/ad_category.dart';
import '../features/categories/domain/ad_subcategory.dart';
import '../features/categories/domain/category_groups.dart';
import '../features/categories/domain/category_hub.dart';
import 'app_routes.dart';

/// Marks a category page that was opened from the category above it.
///
/// Back pops that page, so the parent keeps its scroll position, sort, and
/// filters. A direct link has no mark, and Back follows the category parent.
const categoryLevelExtra = 'category-level';

/// The category directly above [slug], using the catalog parent rather than
/// the display name.
String? immediateCategoryParent(String slug) {
  final nested = nestedCategoryParent(slug);
  if (nested != null) return nested;
  final group = categoryGroupParent(slug);
  if (group != null) return group;
  for (final groupSlug in const [
    'fashion-men',
    'fashion-women',
    'fashion-children',
    'games',
  ]) {
    final tiles = categoryGroupTiles(groupSlug);
    if (tiles != null && tiles.any((tile) => tile.slug == slug)) {
      return groupSlug;
    }
  }
  return AdSubcategory.parentOf(slug)?.slug;
}

/// Where Back should go when this address was opened directly.
///
/// Null means the page under this one is already the right parent, so Back
/// can pop. A main category returns null because its parent is the category
/// list already sitting underneath it.
String? categoryBackLocation(Uri uri) {
  final segments = uri.pathSegments;
  if (segments.isEmpty || segments.first != 'categories' || segments.length < 2) {
    return null;
  }
  final slug = segments[1];
  final onFeed = segments.length >= 3 && segments[2] == 'feed';
  final subcategory = uri.queryParameters['subcategory'];
  final String? parent;
  if (onFeed) {
    parent = subcategory == null || subcategory.isEmpty
        ? (AdCategory.fromSlug(slug) == null
              ? immediateCategoryParent(slug) ?? slug
              : slug)
        : immediateCategoryParent(subcategory) ?? slug;
  } else if (AdCategory.fromSlug(slug) != null) {
    return null;
  } else {
    parent = immediateCategoryParent(slug);
  }
  if (parent == null || parent.isEmpty) return null;
  final location = categoryLocation(parent);
  if (_samePlace(location, uri)) return null;
  return location;
}

/// Stable address for a category or subcategory page.
String categoryLocation(String slug) {
  if (AdCategory.fromSlug(slug) != null || categoryHasChildCards(slug)) {
    return AppRoutes.category(slug);
  }
  final owner = AdSubcategory.parentOf(slug);
  if (owner != null) {
    return AppRoutes.categoryFeed(owner.slug, subcategory: slug);
  }
  return AppRoutes.category(slug);
}

/// Opens the next category level without dropping the page underneath.
///
/// Returns false when this screen is not inside the app router, so the caller
/// can update the current page instead of pushing a route that does not exist.
bool pushCategoryLevel(BuildContext context, String location) {
  final router = GoRouter.maybeOf(context);
  if (router == null) return false;
  pushWithoutShellKeyClash(router, location, extra: categoryLevelExtra);
  return true;
}

/// A full-screen route is already above the tab shell.
///
/// Pushing another tab address in that state makes go_router clone the shell
/// with the same page key, which fails Flutter's navigator key check.
bool shellIsCovered(GoRouter router) {
  final matches = router.routerDelegate.currentConfiguration.matches;
  if (matches.length < 2) return false;
  var sawShell = false;
  for (final match in matches) {
    if (match is ShellRouteMatch) sawShell = true;
  }
  return sawShell && matches.last is! ShellRouteMatch;
}

/// Tab addresses live inside the shell. Everything else is already a root page.
bool isShellLocation(String location) {
  final path = Uri.parse(location).path;
  return path == AppRoutes.home ||
      path == AppRoutes.addAd ||
      path == AppRoutes.chats ||
      path == AppRoutes.profile ||
      path == AppRoutes.categories ||
      path.startsWith('${AppRoutes.categories}/');
}

/// Root-navigator copy of a tab address, used only while the shell is covered.
String liftedShellLocation(String location) {
  final uri = Uri.parse(location);
  return uri.replace(path: '/overlay${uri.path}').toString();
}

/// Pushes [location] without putting two copies of the shell on one navigator.
void pushWithoutShellKeyClash(
  GoRouter router,
  String location, {
  Object? extra,
}) {
  final destination = shellIsCovered(router) && isShellLocation(location)
      ? liftedShellLocation(location)
      : location;
  router.push(destination, extra: extra);
}

/// Resolves a category path segment to the screen that should show it.
({String slug, String? subcategorySlug, String? groupSlug})
categoryScreenTarget(String raw, {String? subcategory}) {
  final requested = subcategory == null || subcategory.isEmpty
      ? null
      : subcategory;
  final groupParent = categoryGroupParent(raw);
  if (groupParent != null && categoryGroupTiles(raw) != null) {
    if (requested == null) {
      return (slug: groupParent, subcategorySlug: null, groupSlug: raw);
    }
    return (slug: groupParent, subcategorySlug: requested, groupSlug: null);
  }
  if (AdCategory.fromSlug(raw) != null) {
    return (slug: raw, subcategorySlug: requested, groupSlug: null);
  }
  final owner = AdSubcategory.parentOf(raw);
  if (owner != null) {
    return (
      slug: owner.slug,
      subcategorySlug: requested ?? raw,
      groupSlug: null,
    );
  }
  return (slug: raw, subcategorySlug: requested, groupSlug: null);
}

bool _samePlace(String location, Uri current) {
  final next = Uri.parse(location);
  if (next.path != current.path) return false;
  return (next.queryParameters['subcategory'] ?? '') ==
      (current.queryParameters['subcategory'] ?? '');
}
