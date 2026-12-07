# Remote support (#1, #2): on-demand Tailscale tailnet + network adb, controlled from
# Settings > Network & internet > Remote support. A product ships it by inheriting this file:
#
#   $(call inherit-product, hardware/radicales/remotesupport/remotesupport.mk)
#
# Without it, tailscaled and its policy are not built and Settings hides the page.

PRODUCT_PACKAGES += tailscaled

SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += hardware/radicales/remotesupport/sepolicy
