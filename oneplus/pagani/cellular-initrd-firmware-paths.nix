# Stock OnePlus 13T (pagani) 2.400 firmware required in the initrd when the
# cellular DTS/config enables the built-in IPA driver: IPA probes before
# rootfs and requests ipa_fws.mdt on the first boot.  The modem remoteproc
# firmware (modem.mdt/modem_dtb.mdt) and modem_pr tree only need to be in
# stage-2 /lib/firmware.  Blobs stay outside the repository.
[
  "qcom/sm8750/oneplus/pagani/ipa_fws.mdt"
  "qcom/sm8750/oneplus/pagani/ipa_fws.b00"
  "qcom/sm8750/oneplus/pagani/ipa_fws.b01"
  "qcom/sm8750/oneplus/pagani/ipa_fws.b02"
  "qcom/sm8750/oneplus/pagani/ipa_fws.b03"
  "qcom/sm8750/oneplus/pagani/ipa_fws.b04"
]
