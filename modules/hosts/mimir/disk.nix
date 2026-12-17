{ den, ... }:
{
  den.aspects.mimir.includes = [ den.aspects.disko ];

  den.aspects.mimir.nixos = {
    # Disk device names were never recorded and /dev/sdX order is not stable.
    # Before running disko, check `lsblk -o NAME,PATH,SIZE,MODEL,SERIAL` in the
    # installer and replace both devices with their /dev/disk/by-id/ paths:
    # `main` is the 256 GB SATA SSD, `data` the 4 TB Seagate Exos HDD.
    # Disko erases both.
    disko.devices.disk.main = {
      type = "disk";
      device = "/dev/sda";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            priority = 1;
            name = "ESP";
            start = "1M";
            end = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };

          root = {
            size = "100%";
            content = {
              type = "zfs";
              pool = "zroot";
            };
          };
        };
      };
    };

    disko.devices.disk.data = {
      type = "disk";
      device = "/dev/sdb";
      content = {
        type = "gpt";
        partitions.tank = {
          size = "100%";
          content = {
            type = "zfs";
            pool = "tank";
          };
        };
      };
    };

    disko.devices.zpool.zroot = {
      type = "zpool";
      options = {
        ashift = "12";
        autotrim = "on";
      };
      rootFsOptions = {
        compression = "zstd";
        atime = "off";
        mountpoint = "none";
      };
      datasets = {
        root = {
          type = "zfs_fs";
          mountpoint = "/";
        };
        nix = {
          type = "zfs_fs";
          mountpoint = "/nix";
        };
        home = {
          type = "zfs_fs";
          mountpoint = "/home";
        };
        var = {
          type = "zfs_fs";
          mountpoint = "/var";
        };
        # Incus owns all children of this dataset, not the host datasets.
        incus = {
          type = "zfs_fs";
          options.mountpoint = "none";
        };
      };
    };

    # Bulk data on the HDD (no redundancy). Guests get datasets shared in.
    disko.devices.zpool.tank = {
      type = "zpool";
      options.ashift = "12";
      rootFsOptions = {
        compression = "zstd";
        atime = "off";
        xattr = "sa";
        acltype = "posixacl";
        mountpoint = "none";
      };
      datasets = {
        # Large, already-compressed video files.
        media = {
          type = "zfs_fs";
          mountpoint = "/srv/media";
          options.recordsize = "1M";
        };
        photos = {
          type = "zfs_fs";
          mountpoint = "/srv/photos";
        };
      };
    };
  };
}
