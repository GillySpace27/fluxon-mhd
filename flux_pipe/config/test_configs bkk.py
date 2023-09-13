import config_reader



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


print("\nPrinting specific variables::\n-----------------------------")
print("batch_name : ", configs["batch_name"])
print(" ")
print("test_var : ", varbs["test_var"])
print(" ")
print("FL_PREFIX : ", envs["FL_PREFIX"])
print(" ")
