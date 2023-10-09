import os
import sys
import configparser
import json

import ast

class ConfigManager:

    def __init__(self, config_file='flux_pipe/config/config.ini', \
                 vars_filename='variables.json', rc_path='~/.zshrc'\
                 , verbose=False):
        self.config_file = config_file
        self.vars_filename = vars_filename
        self.verbose = verbose

        self.rc_path = rc_path
        self.abs_rc_path = os.path.expanduser(rc_path)

        self.the_config         = {}
        self.fl_prefix          = None
        self.abs_config_file    = None
        self.selected_section   = None
        # Marker to identify lines added by this class
        self.MARKER = "# Added by ConfigManager"

        self.config = configparser.ConfigParser()
        self.read_config_file()
        self.secondary_calculations()

        self.select_vars_file(self.vars_filename)

        # print(self.MARKER)


    ################################
    # CONFIGURATIONS

    def read_config_file(self):
        if self.verbose:
            print("\n\nReading Configuration File...", end="")
        if self.fl_prefix is None:
            try:
                self.fl_prefix = os.environ["fl_prefix"]
            except KeyError:
                try:
                    self.fl_prefix = os.environ["FL_PREFIX"]
                except KeyError:
                    self.fl_prefix = os.getcwd().split('flux_pipe')[0]
                    # raise Exception("No fluxon directory found. Please set the environment variable 'fl_prefix' or 'FL_PREFIX'.")
                    # from path_helper2 import get_fluxon_dirs
                    # self.fl_prefix = get_fluxon_dirs()[0]

        self.abs_config_file = os.path.join(self.fl_prefix, self.config_file)  # Use class attribute

        file_exists = os.path.exists(self.abs_config_file)
        if not file_exists:
            print(f"\n\tNo config file found at {self.abs_config_file}\n")
            sys.exit(1)

        self.config.read(self.abs_config_file)  # Use class attribute

        if len(self.config.sections()) < 1:
            print(f"\n\tNo sections found in {self.abs_config_file}\n")
            sys.exit(1)

        if self.verbose:
            print("\n\tAvailable sections:", self.config.sections())

        self.select_section()

    def select_section(self, config_name=None):
        try:
            if config_name is None:
                config_name = self.config["DEFAULT"]['config_name']  # Use class attribute
            if self.verbose:
                print(f"\n\nLoading Configuration [{config_name}]...", end="")

            self.the_config = dict(self.config[config_name])
            self.selected_section = config_name

        except KeyError:
            print(f"Section '{config_name}' not found in {self.abs_config_file}. Available sections are {self.config.sections()}.")
            sys.exit(1)
        return self.the_config

    def secondary_calculations(self):
        self.the_config['abs_rc_path'] = self.abs_rc_path  # Use class attribute
        self.the_config["run_script"] = os.path.join(self.the_config['fl_prefix'], self.the_config["run_script"])
        self.the_config["rotations"] = ast.literal_eval(self.the_config["rotations"])
        self.the_config["fluxon_count"] = ast.literal_eval(self.the_config["fluxon_count"])
        self.the_config["n_jobs"] = str(len(self.the_config["rotations"]) * len(self.the_config["fluxon_count"]))

        self.set_env('RC_PATH', self.the_config['abs_rc_path'])
        self.set_env('PL_PREFIX', self.the_config['pl_prefix'])
        self.set_env('FL_PREFIX', self.the_config['fl_prefix'])
        self.set_env('WHICH_CONFIG', self.the_config['config_name'])

    def get_configs(self, config_name=None, print_one=False, verbose=None, silent=False):
        if verbose is None:
            verbose = self.verbose

        if silent:
            verbose = False

        if config_name is not None:
            self.select_section(config_name)

        if verbose or print_one:
            self.print_one_config(self.the_config)
        # else:
        #     print("\n Done!\n\n")

        return self.the_config  # Optional, but may be useful

    def print_config(self, config_name=None):
        """
        Print a configuration.

        Parameters
        ----------
        config_name : str, optional
            The name of the configuration to print, by default None
        """
        if config_name is None:
            print("\nAll configurations:\n~~~~~~~~~~~~~~~~~~~~~~~")
            for section in self.config.items():
                sect = section[1]
                print(section[0])
                for key in sect:
                    print(f"\t{key}: {sect[key]}")
                print("")
        else:
            self.print_one_config(self.config[config_name])
        print("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n")

    def print_one_config(self, config):
        """
        Print a specific configuration.

        Parameters
        ----------
        config : dict
            The loaded configuration as a dictionary
        """
        print('\n(py) Configuration loaded!\n~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~')
        name = config['config_name']
        print(f'\n[{name}]')
        for key in sorted(config):
            print(f"\t{key}\t  =  {config[key]}")

    def select_config_file(self, filename, section):
        self.config.read(filename)
        self.select_section(section)



    ################################
    # VARIABLES

    def select_vars_file(self, filename):
        self.vars_filename = filename
        self.ensure_json_file_exists()

    def ensure_json_file_exists(self):
        if not os.path.exists(self.vars_filename):
            with open(self.vars_filename, 'w') as f:
                json.dump({}, f)

    def read_json_file(self, filename=None):
        if filename is None:
            filename = self.vars_filename
        try:
            with open(filename, 'r') as f:
                json_text = f.read()
            return json.loads(json_text)
        except FileNotFoundError:
            raise Exception(f"Could not open file '{filename}'")

    def write_json_file(self, data, filename=None):
        if filename is None:
            filename = self.vars_filename
        try:
            with open(filename, 'w') as f:
                f.write(json.dumps(data))
        except FileNotFoundError:
            raise Exception(f"Could not open file '{filename}'")

    def delete_all_vars(self, should_print=False):
        self.write_json_file({})
        if should_print:
            print("\nAll variables have been deleted from the JSON file.\n")

    def set_variable(self, var_name, new_value):
        data = self.read_json_file()
        data[var_name] = new_value
        self.write_json_file(data)
        return new_value

    def get_variable(self, var_name):
        data = self.read_json_file()
        if var_name not in data:
            raise Exception(f"Variable not found: {var_name}")
        return data[var_name]

    def print_all_variables(self, data=None):
        if data is None:
            data = self.read_json_file()
        print("\nAll variables from JSON file:\n")
        if data:
            max_key_length = max(len(key) for key in data.keys())
            for key in sorted(data.keys()):
                print(f"\t{key.ljust(max_key_length)} : {data[key]}")
        else:
            print("\tNo variables found.\n")
        print()

    def get_vars(self, verbose=None, silent=False):
        if verbose is None:
            verbose = self.verbose
        if not silent:
            print("\nLoading Vars...", end="")
        data = self.read_json_file()
        if verbose and not silent:
            self.print_all_variables(data)
        return data


    ################################
    # ENV VARIABLES

    def set_env(self, key, value):
        os.environ[key] = value
        line_to_add = f"export {key}={value} {self.MARKER}\n"  # Added marker
        with open(self.abs_rc_path, 'a+', encoding="utf-8") as file:
            file.write(line_to_add)
            if self.verbose:
                print(f"\tSet {key} to {os.environ[key]}")

    def append_env_value(self, key, values):
        values_str = ":".join(values)
        line_to_append = f'export {key}="${{{key}}}:{values_str}" {self.MARKER}\n'  # Added marker
        with open(self.abs_rc_path, 'a+', encoding="utf-8") as file:
            file.write(line_to_append)
            if self.verbose:
                print(f"\tAdded {values_str} to {key}")

    def get_env(self, key, default=None):
        return os.environ.get(key, default)

    def print_all_envs(self):
        max_key_length = max(len(key) for key in os.environ.keys())
        for key, value in sorted(os.environ.items()):
            print(f"{key.rjust(max_key_length)}  =  {value}")

    def get_envs(self, verbose=None, silent=False):
        if verbose is None:
            verbose = self.verbose
        if verbose:
            print("\nEnvironment Variables:\n~~~~~~~~~~~~~~~~~~~~~~~\n")
            self.print_all_envs()
        return os.environ.copy()

    def remove_added_envs(self):
        """Remove all environment variables added by this class from the RC file."""
        with open(self.abs_rc_path, 'r', encoding="utf-8") as file:
            lines = file.readlines()

        # Remove lines that have the marker
        lines = [line for line in lines if self.MARKER not in line]

        with open(self.abs_rc_path, 'w', encoding="utf-8") as file:
            file.writelines(lines)
            if self.verbose:
                print("\tRemoved all added environment variables.")


    ################################
    # Main Functions
    def get_all(self, verbose=None, silent=True):
        if verbose is None:
            verbose = self.verbose
        envs = self.get_envs(verbose=verbose, silent=silent)
        configs = self.get_configs(verbose=verbose, silent=silent)
        varbs = self.get_vars(verbose=verbose, silent=silent)
        return configs, varbs, envs

    def test_reader(self, verbose = True, silent=False):
        """ Test the functions of the reader file """
        self.delete_all_vars()
        self.set_variable("test_var", "test_value")
        configs, varbs, envs = self.get_all(verbose=verbose, silent=silent)
        return configs, varbs, envs

if __name__ == "__main__":
    # Initialize the ConfigManager
    config_manager = ConfigManager()
    # config_manager.select_config_file('your_config.ini', 'your_section')
    configs, varbs, envs = config_manager.get_all(verbose=True, silent=False)



# # Example usage
# config_manager = ConfigManager(abs_rc_path="path/to/your/rc/file", verbose=True)
# config_manager.set_env("TEST_KEY", "TEST_VALUE")
# config_manager.append_env_value("PATH", ["new/path1", "new/path2"])
# config_manager.remove_added_envs()




    # def set_env(self, key, value, verbose=False):
    #     if key not in os.environ or os.environ[key] != value:
    #         os.environ[key] = value
    #         with open(self.abs_rc_path, 'a+', encoding="utf-8") as file:
    #             file.write(f"export {key}={value}\n")
    #             if self.verbose:
    #                 print(f"\tSet {key} to {os.environ[key]}")

    # def append_env_value(self, key, value, verbose=None):
    #     if not isinstance(value, list):
    #         value = [value]

    #     if verbose is None:
    #         verbose = self.verbose

    #     for val in value:
    #         os.environ[key] = os.environ.get(key, "") + ":" + val

    #         with open(self.abs_rc_path, 'a+', encoding="utf-8") as file:
    #             file.write(f"export {key}=${{{key}}}:{val}\n")
    #             if self.verbose:
    #                 print(f"\tAdded {val} to {key}")

    # def append_env_value(self, key, values):
    #     """Append values to an environment variable in the RC file."""
    #     values_str = ":".join(values)
    #     line_to_append = f'export {key}="${{{key}}}:{values_str}"\n'

    #     with open(self.abs_rc_path, 'a+', encoding="utf-8") as file:
    #         file.write(line_to_append)


    # def get_env(self, key, default=None):
    #     return os.environ.get(key, default)

    # def print_all_envs(self):
    #     max_key_length = max(len(key) for key in os.environ.keys())
    #     for key, value in sorted(os.environ.items()):
    #         print(f"{key.rjust(max_key_length)}  =  {value}")

    # def get_envs(self, verbose=False, silent=False):
    #     if verbose is None:
    #         verbose = self.verbose
    #     if not silent:
    #         print("\nLoading Envs... Done!")
    #     if verbose and not silent:
    #         print("\nEnvironment Variables:\n~~~~~~~~~~~~~~~~~~~~~~~\n")
    #         self.print_all_envs()
    #     return os.environ.copy()
