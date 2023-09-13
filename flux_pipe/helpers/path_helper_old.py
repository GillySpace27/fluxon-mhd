import os
import sys
# from flux_pipe.config.ConfigManager import ConfigManager

# configManager = ConfigManager()
# configs, _, _ = configManager.get_all()
# default_root_dir = configs["fl_prefix"]
default_root_dir = os.environ.get('FL_PREFIX') or \
                    os.environ.get('fl_prefix') or \
                    os.path.join("../../", os.getcwd())

# print(f"Default root directory: {default_root_dir}\n")



def update_path(dirs_to_add, env_var="PATH", do_print=False):
    """Generic function to update an environment variable with new directories.

    Parameters
    ----------
    dirs_to_add : list of str
        Directories to be added
    env_var : str
        Environment variable to be updated, default is "PATH"
    do_print : bool
        Flag to print updates, default is False
    """
    current_path = os.environ.get(env_var, '')
    path_set = set(current_path.split(os.pathsep))
    path_set.update(dirs_to_add)

    new_path = os.pathsep.join(path_set)
    os.environ[env_var] = new_path

    sys.path.append(new_path)

    if do_print:
        print(f"Updated {env_var}: {new_path}")

def add_dir_tree_to_path(root_dir=None, env_var="PATH"):
    """Adds a directory and all its subdirectories to an environment variable."""
    root_dir = root_dir or default_root_dir
    dir_tree = [dirpath for dirpath, _, _ in os.walk(root_dir)]
    update_path(dir_tree, env_var)

def add_top_level_dirs_to_path(root_dir=None, env_var="PATH"):
    """Adds top-level directories under a root directory to an environment variable."""
    root_dir = root_dir or default_root_dir
    top_level_dirs = [os.path.join(root_dir, d) for d in os.listdir(root_dir)
                      if os.path.isdir(os.path.join(root_dir, d))]
    update_path(top_level_dirs, env_var)

def add_fluxon_dirs_to_path(do_print=False):
    """Add the fluxon directories to the system path."""
    dirs_to_add = get_fluxon_dirs()

    update_path(dirs_to_add, "PATH", do_print)
    update_path(dirs_to_add, env_var="PYTHONPATH", do_print=do_print)



FLUXON_DIR_SUFFIX = 'fluxon-mhd'

def get_fluxon_dirs():
    """Identify and return the fluxon directories based on various heuristics."""
    # Try to get the root directory from environment variables
    fl_prefix = os.environ.get('FL_PREFIX', None) or os.environ.get('fl_prefix', None)

    if fl_prefix and fl_prefix.endswith(FLUXON_DIR_SUFFIX):
        return append_fluxon_dirs(fl_prefix)

    # Try to get the root directory from the current working directory
    cwd = os.getcwd()
    if FLUXON_DIR_SUFFIX in cwd:
        root_path = os.path.join(cwd.split(FLUXON_DIR_SUFFIX)[0], FLUXON_DIR_SUFFIX)
        return append_fluxon_dirs(root_path)

    # Search for the fluxon directory in the current directory
    for dir_name in list_directories(cwd):
        if dir_name.endswith(FLUXON_DIR_SUFFIX):
            root_path = os.path.join(cwd, dir_name)
            return append_fluxon_dirs(root_path)

    # If no directories are found, raise an exception or return an empty list
    raise Exception(f"No {FLUXON_DIR_SUFFIX} directories found.")


def append_fluxon_dirs(root_path):
    """Append fluxon directories to the list given the root directory."""
    return [
        root_path,
        os.path.join(root_path, 'flux-pipe'),
        os.path.join(root_path, 'flux-pipe', 'plotting')
    ]

def list_directories(path):
    """List the directories in a given path."""
    return [entry.name for entry in os.scandir(path) if entry.is_dir()]

# Example usages
add_fluxon_dirs_to_path()



# def get_fluxon_dirs():
#     """Identify and return the fluxon directories based on various heuristics."""
#     dirs_to_add = []
#     fl_prefix = os.environ.get('FL_PREFIX') or \
#                 os.environ.get('fl_prefix') or \
#                 os.path.join("../../", os.getcwd())

#     if fl_prefix:
#         if fl_prefix.endswith('/fluxon-mhd'):
#             return append_fluxon_dirs(fl_prefix)

#     elif '/fluxon-mhd' in os.getcwd():
#         root_path = os.getcwd().split('/fluxon-mhd')[0] + '/fluxon-mhd'
#         return append_fluxon_dirs(root_path)

#     else:
#         cwd = os.getcwd()
#         for dir_name in list_directories(cwd):
#             if dir_name.endswith('fluxon-mhd'):
#                 root_path = os.path.join(cwd, dir_name)
#                 return append_fluxon_dirs(root_path)

#     return dirs_to_add