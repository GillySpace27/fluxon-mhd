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
    if env_var != DEFAULT_ENV_VAR:
        for pth in dirs_to_add:
            sys.path.append(pth)

    if do_print:
        print(f"\n\nUpdated {env_var}: ")
        a = [print(x) for x in sorted(os.environ[env_var].split(":"))]
        print("\n\nSystem path:")
        a=[print(x) for x in sys.path]
        print("\n\n")


def add_fluxon_dirs_to_path(do_print=False):
    """Add the fluxon directories to the system path."""
    dirs_to_add = get_fluxon_dirs()
    # update_path(dirs_to_add, DEFAULT_ENV_VAR, do_print)
    update_path(dirs_to_add, env_var="PYTHONPATH", do_print=do_print)
    # a = [print(x) for x in dirs_to_add]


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

    pipe_dir = os.path.join(root_path, 'flux_pipe')

    dir_list = [root_path, pipe_dir]
    all_dirs = list_directories(pipe_dir)

    for dirname in all_dirs:
        dir_list.append(os.path.join(pipe_dir, dirname))
    return dir_list


def list_directories(path):
    """List the directories in a given path."""
    return [entry.name for entry in os.scandir(path) if entry.is_dir() \
            and not ("_" == entry.name[0] or "__" in entry.name)]

if __name__ == "__main__":
    # Example usage
    add_fluxon_dirs_to_path(False)
    # print(" ")
    # print("PATH = ", os.environ.get("PATH"))
    # print(" ")
    # print("PYTHONPATH = ", os.environ.get("PYTHONPATH"))

    from ConfigManager import ConfigManager

    manager = ConfigManager(verbose=True)
    manager.get_all()

# export FL_PREFIX=/Users/cgilbert/vscode/fluxons/fluxon-mhd
# export PATH=/Users/cgilbert/vscode/fluxons/fluxon-mhd:/Users/cgilbert/vscode/fluxons/fluxon-mhd/flux_pipe:/Users/cgilbert/vscode/fluxons/fluxon-mhd/flux_pipe/plotting:/opt/homebrew/anaconda3/envs/fluxArm/bin:/Users/cgilbert/opt/anaconda3/condabin:/opt/homebrew:/Users/cgilbert/perl5/perlbrew/bin:/Users/cgilbert/perl5/perlbrew/perls/perl-5.32.0/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Users/cgilbert/opt/anaconda3/bin:/Users/cgilbert/opt/anaconda3/envs:/opt/homebrew/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Library/TeX/texbin:/Library/Apple/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Users/cgilbert/vscode/fluxons/fluxon-mhd
# export RC_PATH=~/.zshrc
# export ABS_RC_PATH=/Users/cgilbert/.zshrc
# export PL_PREFIX=/Users/cgilbert/perl5/
# export fl_prefix=/Users/cgilbert/vscode/fluxons/fluxon-mhd
# export WHICH_CONFIG=Test_Config
# export PDLLIB=$PDLLIB:/Users/cgilbert/vscode/fluxons/fluxon-mhd/pdl/PDL/magnetograms
# export PERL5LIB=$PERL5LIB:/Users/cgilbert/vscode/fluxons/fluxon-mhd/pdl/PDL/magnetograms