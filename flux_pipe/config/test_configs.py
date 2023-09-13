from configmanager import ConfigManager

config_reader = ConfigManager()

configs, varbs, envs = config_reader.get_all(verbose=True, silent=True)

print("\nRaw Printing of Returns:\n-----------------------------")

print("")
print("",  end="\n\n\n\n")
print(varbs)
print(configs, end="\n\n\n\n")
print(varbs, end="\n\n\n\n")
print(envs, end="\n\n\n\n")

print("\nFancy Internal Printing\n-----------------------------")

config_reader.test_reader()


print("\n\nPrinting specific variables:\n-----------------------------\n")
print("config -> batch_name :\t", configs["batch_name"])
print(" ")
print("var -> test_var :\t", varbs["test_var"])
print(" ")
print("env -> FL_PREFIX :\t", envs["FL_PREFIX"])
print(" ")
