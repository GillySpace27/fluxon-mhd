"""
Download a Magnetogram for a Particular Carrington Rotation
===========================================================

This script automates the process of downloading a magnetogram for a specific Carrington Rotation (CR).
It provides options to specify the CR, data directory, reduction factor, and whether to force download the files.

Usage:
    python get_magnetograms.py [--cr CARRINGTON_ROTATION] [--datdir DATA_DIRECTORY]
                               [--reduce REDUCTION_FACTOR] [--do_download DOWNLOAD_FLAG]

Arguments:
    --cr:           The Carrington Rotation for which the magnetogram is to be downloaded. Default is 2219.
    --datdir:       The directory where the downloaded data will be stored. Default is '../fluxon-data'.
    --reduce:       The factor by which the magnetogram is reduced. Default is 5.
    --do_download:  Flag to force download the files. Default is 0 (False).

Functions:
    get_magnetogram_file:  Fetches the magnetogram file based on the provided arguments.
    write_magnetogram_params: Writes the parameters of the downloaded magnetogram to a file.

Example:
    python get_magnetograms.py --cr 2220 --datdir '/path/to/data' --reduce 4 --do_download 1

Author:
    Gilly <gilly@swri.org> (and others!)

Dependencies:
    argparse, py_pipe_helper
"""

import argparse
# from py_pipe_helper import get_magnetogram_file, write_magnetogram_params


def get_magnetogram_file(cr=None, date=None, datdir=None, email=None,
                         force_download=False, reduce = False):
    """
    Grabs HMI data.

    Parameters
    ----------
    cr : int
        Carrington rotation number.
    date : str
        Date in YYYY-MM-DD format.
    data_dir : str, optional
        Directory where data will be stored. If not specified, default directories will be used.

    Returns
    -------
    big_path : str
        Path to the full resolution magnetogram file.
    small_path : str
        Path to the reduced resolution magnetogram file.
    """

    # Set the download account
    try:
        jsoc_email = email or os.environ["JSOC_EMAIL"]
    except KeyError:
        jsoc_email = default_email

    # Set the Carrington rotation number
    if cr is not None:
        CR = cr
        date = sunpy.coordinates.sun.carrington_rotation_time(CR)
    elif date is not None:
        CR = int(sunpy.coordinates.sun.carrington_rotation_number(date))
    else:
        raise ValueError("Must specify either cr or date!")
    mag_dir = make_mag_dir(datdir)

    print("\n~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~")
    print(f"(py) Getting Magnetogram for CR{CR}, from {date}...")
    print("~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n")

    hmi_object = Path(mag_dir)
    file_list = list(hmi_object.iterdir())
    print("\tSearching for file...")
    found_file = False
    file = None
    for file in file_list:
        if str(CR)+"_r1_" in str(file):
            print(f"\t\tFound '{os.path.basename(file)}' in '{shorten_path(mag_dir)}'")
            found_file = True
            break

    if found_file:
        if force_download:
            print("\tForcing redownload...")
        else:
            small_path = reduce_mag_file(file, reduce, force=force_download)
            return file, small_path

    # c = drms.Client()
    # Generate a search
    crot = a.jsoc.PrimeKey('CAR_ROT', str(CR))
    res = Fido.search(a.jsoc.Series('hmi.Synoptic_Mr_polfil_720s'), crot,
                    a.jsoc.Notify(jsoc_email))

    # Once the query is made and trimmed down...
    big_path = os.path.join(mag_dir, f"CR{CR}_r1_hmi.fits")
    # hmi_path = hmidat+'/{file}.fits'

    print("\tDownloading HMI from JSOC...")

    out = Fido.fetch(res, path=mag_dir)
    assert len(out) > 0, "No files found!"

    hmi_path_out = out[0]
    os.rename(hmi_path_out, big_path)
    print(f"\n\tSaved to {big_path}\n")

    small_path = reduce_mag_file(big_path, reduce, force=force_download)
    return big_path, small_path


def reduce_mag_file(mag_file, reduction=3, force=False):
    """Reduces the size of a magnetogram FITS file by a given factor.

    Parameters
    ----------
    mag_file : str
        Path to input magnetogram file
    reduction : int, optional
        Reduction factor. Defaults to 3.
    force : bool, optional
        Overwrite toggle. Defaults to False.

    Returns
    -------
    small_file: str
        Path to the reduced resolution magnetogram file.
    """

    small_file = PosixPath(str(mag_file).replace("_r1_", f"_r{reduction}_"))
    # reduce the FITS image
    print(f"\tReducing image size by a factor of {reduction}...", end="")
    if not os.path.exists(small_file) or force:
        small_file = reduce_fits_image(mag_file, small_file,
                                       target_resolution=None, reduction_amount=reduction)
        # print("Success!\n")
    else:
        print("Skipped! Reduced file already exists:")
        # print("\t\t", shorten_path(str(small_file), 2))
        ### WORKING HERE
        print(f"\t\tFound '{os.path.basename(small_file)}' in '\
              {shorten_path(os.path.dirname(small_file))}'")
        print("\n\t\t\t```````````````````````````````\n \n\n")

    return small_file


datdir = '../fluxon-data'

# create the argument parser
parser = argparse.ArgumentParser(
    description='This script downloads a magnetogram for a particular Carrington Rotation')
parser.add_argument('--cr', type=int, default=2219, help='Carrington Rotation')
parser.add_argument('--datdir', type=str,
                    default=datdir, help='data directory')
parser.add_argument('--reduce', type=int, default=5,
                    help='factor by which the magnetogram is reduced')
parser.add_argument('--do_download', type=int,
                    default=0, help='download the files')
args = parser.parse_args()

# get the magnetogram files
big_path, small_path = get_magnetogram_file(
    cr=args.cr, datdir=args.datdir, force_download=args.do_download, reduce=args.reduce)

# write the magnetogram parameters
# write_magnetogram_params(args.datdir, args.cr, small_path, args.reduce)
