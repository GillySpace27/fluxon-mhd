import os
import sys

# Constants
FLUXON_DIR_SUFFIX = 'fluxon-mhd'
ENV_FL_PREFIX = 'FL_PREFIX'
DEFAULT_ENV_VAR = "PATH"

# Default root directory
default_root_dir = os.environ.get(ENV_FL_PREFIX) or \
                   os.environ.get(ENV_FL_PREFIX.lower()) or \
                   os.path.join("../../", os.getcwd())


def update_path(dirs_to_add, env_var=DEFAULT_ENV_VAR, do_print=False):
    """Update an environment variable with new directories."""
    current_path = os.environ.get(env_var, '')
    path_set = set(current_path.split(os.pathsep))
    path_set.update(dirs_to_add)

    new_path = os.pathsep.join(path_set)
    os.environ[env_var] = new_path
    sys.path.append(new_path)

    if do_print:
        print(f"Updated {env_var}: {new_path}")


def add_fluxon_dirs_to_path(do_print=False):
    """Add the fluxon directories to the system path."""
    dirs_to_add = get_fluxon_dirs()
    update_path(dirs_to_add, DEFAULT_ENV_VAR, do_print)
    update_path(dirs_to_add, env_var="PYTHONPATH", do_print=do_print)


def get_fluxon_dirs():
    """Identify and return the fluxon directories."""
    fl_prefix = os.environ.get(ENV_FL_PREFIX, None) or os.environ.get(ENV_FL_PREFIX.lower(), None)
    return find_fluxon_dirs(fl_prefix)


def find_fluxon_dirs(fl_prefix):
    """Find and return fluxon directories based on heuristics."""
    if fl_prefix and fl_prefix.endswith(FLUXON_DIR_SUFFIX):
        return append_fluxon_dirs(fl_prefix)

    cwd = os.getcwd()
    if FLUXON_DIR_SUFFIX in cwd:
        root_path = os.path.join(cwd.split(FLUXON_DIR_SUFFIX)[0], FLUXON_DIR_SUFFIX)
        return append_fluxon_dirs(root_path)

    for dir_name in list_directories(cwd):
        if dir_name.endswith(FLUXON_DIR_SUFFIX):
            root_path = os.path.join(cwd, dir_name)
            return append_fluxon_dirs(root_path)

    raise Exception(f"No {FLUXON_DIR_SUFFIX} directories found.")


def append_fluxon_dirs(root_path):
    """Append fluxon directories to the list."""
    return [
        root_path,
        os.path.join(root_path, 'flux-pipe'),
        os.path.join(root_path, 'flux-pipe', 'plotting')
    ]


def list_directories(path):
    """List the directories in a given path."""
    return [entry.name for entry in os.scandir(path) if entry.is_dir()]


# Example usage
# add_fluxon_dirs_to_path()
