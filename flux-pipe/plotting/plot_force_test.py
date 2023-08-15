print("I Ran!")
from plot_fr import get_fluxon_points
import matplotlib.pyplot as plt
import numpy as np
loc1 = "/Users/cgilbert/vscode/fluxons/fluxon-extra/menagerie/test1/fluxon_radial.dat"
loc2 = "/Users/cgilbert/vscode/fluxons/fluxon-extra/menagerie/test1/fluxon_radial_new.dat"

def scatter_fluxon_points(loc, label):
    r0, r1, th0, ph0, a0, th1, ph1, a1, nfluxon = get_fluxon_points(loc, 4, -4)
    # asdf=[(th, ph) for th, ph in zip(th0, ph0)]
    # plt.scatter(ph0/(2*3.1415926), 2*th0/(3.1415926))
    # print(r0)
    # print(r1)
    plt.scatter(ph1/(2*3.1415926), 2*th1/(3.1415926), label=label)

scatter_fluxon_points(loc1, "old")
scatter_fluxon_points(loc2, "new")
plt.legend()
plt.show()