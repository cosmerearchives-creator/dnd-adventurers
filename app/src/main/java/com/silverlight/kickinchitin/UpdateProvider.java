package com.silverlight.kickinchitin;

import androidx.core.content.FileProvider;

/** The updater's own file sharer. Godot's library declares a plain FileProvider, and two
 *  entries with one class name are merged into one, which fails the build. */
public final class UpdateProvider extends FileProvider {
}
