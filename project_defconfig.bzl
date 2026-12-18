load("@bazel_skylib//rules:write_file.bzl", "write_file")

common_configs = [
	"CONFIG_SPECTRA_ISP=y",
	"CONFIG_SPECTRA_ICP=y",
	"CONFIG_SPECTRA_JPEG=y",
	"CONFIG_SPECTRA_SENSOR=y",
	"CONFIG_SPECTRA_USE_CLK_CRM_API=y",
	"CONFIG_SPECTRA_USE_RPMH_DRV_API=y",
	"CONFIG_SPECTRA_LLCC_STALING=y",
]

dependency_config = [
	"CONFIG_TARGET_SYNX_ENABLE=y",
	"CONFIG_INTERCONNECT_QCOM=y",
	"CONFIG_DOMAIN_ID_SECURE_CAMERA=y",
	"CONFIG_DYNAMIC_FD_PORT_CONFIG=y",
	"CONFIG_SECURE_CAMERA_25=y",
	"CONFIG_MSM_MMRM=y",
]

project_configs = select({
    # Project-specific configs
    ":no_project": common_configs,
    ":pineapple": common_configs + dependency_config + [
        "CONFIG_SPECTRA_SECURE_CAMNOC_REG_UPDATE=y",
    ],
    ":sun": common_configs + dependency_config + [
        "CONFIG_SPECTRA_SECURE_DYN_PORT_CFG=y",
        "CONFIG_SPECTRA_SECURE_CAMNOC_REG_UPDATE=y",
    ],
    ":canoe": common_configs,
    ":parrot": [
        "CONFIG_SPECTRA_ISP=y",
        "CONFIG_SPECTRA_ICP=y",
        # TODO: TFE and CRE are off for now.
        #"CONFIG_SPECTRA_TFE=y",
        #"CONFIG_SPECTRA_CRE=y",
        "CONFIG_SPECTRA_SENSOR=y",
        "CONFIG_INTERCONNECT_QCOM=y",
    ],
    ":waipio": [
        "CONFIG_SPECTRA_ISP=y",
        "CONFIG_SPECTRA_ICP=y",
        "CONFIG_SPECTRA_JPEG=y",
        "CONFIG_SPECTRA_SENSOR=y",
        "CONFIG_MSM_MMRM=y",
    ],
    ":kalama": [
        "CONFIG_SPECTRA_ISP=y",
        "CONFIG_SPECTRA_ICP=y",
        "CONFIG_SPECTRA_JPEG=y",
        "CONFIG_SPECTRA_SENSOR=y",
        "CONFIG_SPECTRA_USE_RPMH_DRV_API=y",
        "CONFIG_MSM_MMRM=y",
    ],
})

# Projects with a config_setting in BUILD.bazel; other targets: "none".
_PROJECTS = ["pineapple", "sun", "canoe", "parrot", "waipio", "kalama"]

def _project_transition_impl(settings, attr):
    return {"//modules/camera:project_name": attr.project}

_project_transition = transition(
    implementation = _project_transition_impl,
    inputs = [],
    outputs = ["//modules/camera:project_name"],
)

def _project_file_impl(ctx):
    return [DefaultInfo(files = depset(ctx.files.src))]

_project_file = rule(
    implementation = _project_file_impl,
    attrs = {
        "src": attr.label(allow_single_file = True, cfg = _project_transition),
        "project": attr.string(mandatory = True),
    },
)

"""
Return a label which defines a project-specific defconfig snippet to be
applied on top of the platform defconfig.
"""

def get_project_defconfig(target, variant):
    rule_name = "{}_{}_project_defconfig".format(target, variant)

    write_file(
        name = rule_name + "_unconfigured",
        out = "{}.generated".format(rule_name),
        content = project_configs + [""],
    )

    _project_file(
        name = rule_name,
        src = rule_name + "_unconfigured",
        project = target if target in _PROJECTS else "none",
    )

    return rule_name
